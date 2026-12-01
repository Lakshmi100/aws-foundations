# Test plan: FND-4 Cost and audit guardrails for the organization

Written from the story only, independently of the design.

**Revision 2 (2026-11-22, design feedback round 1).** Changes:
- Posture values are lowercase `lean` and `working`: TC05 and TC06 plan with
  `working`, TC07 with `lean`, TC11 compares against the configured posture,
  TC08 rejects `Heavy`, an empty string and capitalised `Working`. Q10 resolved.
- Baseline snapshot is taken by the implementer, read-only, before the
  `guardrails/` apply, in `${FND4_BASELINE_DIR:-$HOME/.fnd-4-baseline}`. Q6
  resolved.
- Anomaly monitors and subscriptions (interim assumption, owner to confirm at
  the gate): TC12, TC14 and TC15 FAIL only on a second SERVICE monitor or a
  second subscription on the service monitor; other monitors and
  subscriptions are listed in the PR and left alone. Q1 updated.
- AC7 test bucket name stays `fnd4-audit-test-<random>`. Q13 resolved.
- TC44 stays a no-op `update-trail` from ABC Bank; no test calls
  `stop-logging` or `delete-trail`. Q4 updated.
- AC3 is an owner step the script reports as MANUAL. Q8 resolved.
- Output lines confirmed: one per criterion AC1 to AC14, then `REG-TC68` to
  `REG-TC72` (TC74 unchanged).

**Revision 4 (2026-11-24, owner-approved AC8 fix).** CloudTrail delivers an
hour's digest file about 18 minutes into the next hour, so validating the
previous clock hour failed for member accounts on runs early in an hour.
TC31 now validates the clock hour that ended at least one full hour ago, and
TC32's guard is 3 hours after `StartLoggingTime`, so the window always lies
after logging started.

**Revision 5 (2026-11-30, design feedback round 2: SNS topic for budget
alerts).** The owner put an SNS topic in the management account between the
budget and the inbox. Changes:
- New cases TC75 to TC92 cover the alert path. TC75 checks the topic, TC76 its
  tags, TC77 and TC78 its policy, TC79 and TC80 the email subscription,
  TC81 and TC82 the budget notifications' SNS subscriber, TC83 and TC84 the
  owner's test publish and delivery metrics, TC85 the revised AC3 evidence,
  TC86 cost, and TC87 to TC92 regressions.
- TC03 and TC04 are revised so they work whether or not the budget keeps its
  direct email subscriber. The SNS subscriber is required. The direct email
  subscriber is optional, but the choice must be the same on all three
  notifications (Q16).
- TC09 is revised: AC3 evidence is the alert arriving through SNS (TC85).
- TC13 and TC16 stay as written for the story's DAILY email anomaly
  subscription. TC90 states what changes if the owner moves the anomaly
  subscription to SNS (Q17).
- TC62 also reads the topic's tags (TC76). TC64 also counts SNS (TC86).
- New SNS checks report on the existing lines and add no new output line.
  Topic, policy, subscription and notification checks go to AC1. Tags go to
  AC12. Member-account denial goes to AC10. Cost goes to AC13. Regressions
  roll into `REG-TC70` to `REG-TC72` as noted per case.
- An email subscription that is still pending confirmation prints MANUAL on
  AC1 with what the owner must do. It does not print FAIL (TC80).

**Revision 5 gate (2026-12-01, owner approved design Revision 4 and this
plan; design feedback "Round 2 gate decisions").** Changes:
- Q16: the budget keeps both subscribers. TC03, TC81 and TC82 now require,
  on each of the three notifications, exactly one SNS subscriber (the alert
  topic) and exactly one direct EMAIL subscriber (the engineer's email). SNS
  only, or EMAIL only, is FAIL.
- Q17: the anomaly subscription stays on DAILY direct email. TC90's SNS branch
  does not apply; a `costalerts.amazonaws.com` statement in the topic policy is
  FAIL.
- Q18: the owner statement names the management account (root ARN or account
  ID); no `*` principal, conditioned or not. Q19: no topic encryption; any
  `KmsMasterKeyId` is FAIL.
- Design open question 12: the owner confirms with
  `aws sns confirm-subscription ... --authenticate-on-unsubscribe true`.
  `ConfirmationWasAuthenticated` is reported on stderr, never FAIL (TC79).
- Conflict 1: TC89 covers the management and ABC Bank accounts only, like
  REG-TC71. The Offers Platform IAM user and keys recorded by FND-3 are out of
  scope.
- Conflict 2: a pending subscription is reported on AC1 (TC80), not AC3. AC3's
  MANUAL text only names the subscription state.
- Conflict 3: any `NumberOfNotificationsFailed` above 0 is FAIL on AC1 (TC84),
  not a print-only line.
- Conflict 4 (Q20): only the alert arriving through SNS decides AC3 (TC85).
  Whether the direct email arrived is recorded in the PR only.
- Owner inputs for the script (environment, never committed):
  `FND4_TEST_PUBLISH_AT` (UTC time of the TC83 test publish; once set, TC84
  requires at least one delivered notification) and `FND4_AC3_APPLY_TIME`
  (UTC time of the $0.01 apply, TC85).

All cases are checks in `tests/FND-4.sh` against the real accounts. The script
prints one PASS, FAIL or MANUAL line per acceptance criterion; a criterion is
PASS only when every automated case tagged with it passes, and MANUAL when its
automated cases pass but a person still has to check something. Notes that
apply to many cases:

- Profiles are the FND-3 Identity Center profiles: management administrator,
  ABC Bank administrator, Offers Platform administrator (and the ABC Bank
  engineering profile for one regression). Account IDs come from each profile's
  `aws sts get-caller-identity`, never from values written into the script.
- "The engineer's email" is read from the environment (`FND4_ALERT_EMAIL`) or
  from the untracked `.tfvars`. The script compares it but never prints it;
  output shows it masked (for example `l***@***`).
- "The cost tags" means exactly `data-product=aws-foundations`,
  `environment=shared`, `owner=Lakshmi100`,
  `cost-center=offers-platform-portfolio` (keys and values case-sensitive).
- **Baseline (requirement 7, the Nov 22 Q1 decision, design feedback round 1
  item 4).** The implementer takes a read-only JSON snapshot before the
  `guardrails/` apply (before the organization trail is created), outside
  the repo in `${FND4_BASELINE_DIR:-$HOME/.fnd-4-baseline}`, never committed:
  `op-trails.json` (Offers Platform `describe-trails` per region, with
  `get-event-selectors`, `get-insight-selectors` and `get-trail-status` per
  trail), `op-budgets.json`, `op-anomaly-monitors.json`,
  `op-anomaly-subscriptions.json`, and `mgmt-anomaly-monitors.json`,
  `mgmt-anomaly-subscriptions.json` for the management account. A missing or
  unreadable baseline is FAIL for the cases that need it, never skipped.
- The script changes AWS only where a criterion says so: AC7 creates and
  deletes one test S3 bucket in ABC Bank (removed by a `trap` on any exit).
  AC2's `working` posture is only planned, never applied. AC3's $0.01 limit is
  a manual owner step. Checks that a member account cannot change the trail or
  its bucket use either a no-op call (same values as today) or the IAM policy
  simulator, never a real stop or delete.
- "Stubbed response" cases test the script's check functions with canned JSON,
  not by changing AWS.

## Cases
| ID | Covers (AC #) | Type | Scenario | Expected result |
|----|---------------|------|----------|-----------------|
| TC01 | AC1 | positive | Management admin: `aws budgets describe-budgets --account-id <mgmt>`. | Exactly one budget with `BudgetType: COST`, `TimeUnit: MONTHLY`, `BudgetLimit` 100 USD (compared as a number, so `100.0` passes). No cost filters (whole organization). Cost types use unblended cost (not blended, not amortized; credits and refunds treatment as AWS defaults). |
| TC02 | AC1 | positive | `aws budgets describe-notifications-for-budget` for that budget. | Exactly three notifications, each `NotificationType: ACTUAL`, `ComparisonOperator: GREATER_THAN` (AWS's operator for "spend reaches the threshold"), `ThresholdType: PERCENTAGE`, thresholds 50, 80 and 100. |
| TC03 | AC1 | positive | `aws budgets describe-subscribers-for-notification` for each of the three. Revision 5: revised for the SNS path; tightened at the Revision 5 gate (Q16: keep both). | Each notification has exactly one `SubscriptionType: SNS` subscriber whose address is TC75's topic ARN (TC81) and exactly one `SubscriptionType: EMAIL` subscriber whose address equals the engineer's email. No other subscribers. A notification without the direct email subscriber, or without the SNS subscriber, is FAIL. |
| TC04 | AC1 | boundary | Stubbed responses: limit 100.01 or 99.99; thresholds 50/80 only; 50/80/100/100 (duplicate); a 100% `FORECASTED` notification instead of `ACTUAL`; `ThresholdType: ABSOLUTE_VALUE` 100; two cost budgets; zero budgets; an EMAIL subscriber with a different address. Revision 5: the old "subscriber `SNS` is FAIL" item is replaced by TC82's SNS boundaries. | AC1 prints FAIL in every case. |
| TC05 | AC2 | positive | In `guardrails/`: `terraform plan -detailed-exitcode -var <posture variable>=working -out <scratch>`; `terraform show -json` on the plan. | Exit 2. `resource_changes` has exactly one entry with actions other than `no-op`: the budget, action `update` (not replace). The only changed attribute is the limit amount, 100 to 300. Scratch plan file deleted. |
| TC06 | AC2 | negative | Same `working` plan: inspect the budget's notifications and subscribers in the plan. | Thresholds stay 50/80/100 percent of actual and subscribers unchanged; no create or destroy of any resource. |
| TC07 | AC2 | positive | `terraform plan -detailed-exitcode` with no posture override, and again with the posture variable set explicitly to `lean`. Then `describe-budgets`. | Both exit 0 (`lean` is the default and equals the applied state); live limit is 100 USD. This is the "switching back returns it to $100" check: `working` is never applied by the script. |
| TC08 | AC2 | boundary | `terraform plan` with the posture variable set to each unsupported value in turn: `Heavy`, an empty string, `Working` (capitalised). | Each plan fails with a variable validation error; none silently falls back to $100 or produces another limit. Only `lean` and `working` are accepted (Q10, resolved). |
| TC09 | AC3 | positive (MANUAL) | Owner procedure: confirm month-to-date spend above $0.00 (`aws ce get-cost-and-usage`, current month, `UnblendedCost`); set the limit to $0.01 through Terraform and apply; wait for the email; set it back through Terraform and apply. Revision 5: run only after TC79 shows the subscription Confirmed and TC83's test publish has arrived. The evidence is in TC85. | Budget alert email arrives through SNS within 24 hours of the apply (TC85). Script prints MANUAL with the month-to-date figure; screenshot of the email (address masked) and the apply times in the PR. |
| TC10 | AC3 | boundary | Script reads month-to-date unblended cost. | If it is $0.00, AC3 prints MANUAL "wait until month-to-date spend is above $0.00", never PASS. |
| TC11 | AC3 | positive | After the owner resets the limit: `describe-budgets` and `terraform plan -detailed-exitcode` in `guardrails/`. | Limit is 100 USD (`lean`, or 300 if the owner has chosen `working`, matching the configured posture); plan exit 0. A live limit of 0.01 is FAIL. |
| TC12 | AC4 | positive | Management admin: `aws ce get-anomaly-monitors`. | Exactly one monitor with `MonitorType: DIMENSIONAL`, `MonitorDimension: SERVICE`. Other monitors (for example `CUSTOM` or linked-account monitors) do not affect the result; the script lists them (name and type) for the PR. A second SERVICE monitor is FAIL. See Q1. |
| TC13 | AC4 | positive | `aws ce get-anomaly-subscriptions`. | A subscription whose `MonitorArnList` contains TC12's monitor, `Frequency: DAILY`, one `EMAIL` subscriber equal to the engineer's email (the same address as TC03), threshold $10 on absolute total impact, inclusive (`ThresholdExpression` on `ANOMALY_TOTAL_IMPACT_ABSOLUTE` with `GREATER_THAN_OR_EQUAL` 10, or legacy `Threshold: 10`). |
| TC14 | AC4 (Nov 22 Q1 decision) | negative | Compare live monitors with `mgmt-anomaly-monitors.json` (baseline) and `terraform state` in `guardrails/`. | If the baseline had a service monitor, its ARN is the one Terraform manages (imported, not replaced) and no second service monitor exists. If the baseline had none, exactly one exists and it is in state. Two service monitors is FAIL. Every non-service monitor in the baseline still exists, unchanged (left alone), and is listed for the PR. |
| TC15 | AC4 (review Q1) | negative | List all anomaly subscriptions in the management account; compare with `mgmt-anomaly-subscriptions.json` (baseline). | Exactly one subscription whose `MonitorArnList` contains TC12's service monitor: TC13's. A second subscription on the service monitor is FAIL. Subscriptions not on the service monitor are listed for the PR and left alone: each one in the baseline still exists, unchanged. Interim assumption, see Q1. |
| TC16 | AC4 | boundary | Stubbed responses: `Frequency: WEEKLY` or `IMMEDIATE`; threshold 9.99, 100 or 10 percent (`ANOMALY_TOTAL_IMPACT_PERCENTAGE`); `GREATER_THAN` 10 instead of `>=`; `MonitorDimension` missing or a `CUSTOM` monitor; subscriber `SNS`. | AC4 prints FAIL in every case. |
| TC17 | AC5 | positive | Management admin: `aws ce list-cost-allocation-tags --tag-keys data-product environment owner cost-center`. | All four returned, `Type: UserDefined`, `Status: Active`. |
| TC18 | AC5 | boundary | Stubbed responses: one key `Inactive`; a key missing from the list (AWS has not seen it on a billed resource yet); `Owner` active but `owner` not. | AC5 prints FAIL, naming the key. A missing key's message says the tag has not been seen on a billed resource yet. |
| TC19 | AC6 | positive | Management admin, `us-east-1`: `aws cloudtrail describe-trails`. | Exactly one trail with `IsOrganizationTrail: true`, `IsMultiRegionTrail: true`, `LogFileValidationEnabled: true`, `IncludeGlobalServiceEvents: true`, `HomeRegion: us-east-1`, ARN in the management account, `S3BucketName` a bucket owned by the management account. |
| TC20 | AC6 | positive | `aws cloudtrail get-event-selectors` on it. | Management events included with read and write (`ReadWriteType: All`, or advanced selectors with `eventCategory = Management` and no `readOnly` filter). No `ExcludeManagementEventSources`. No data event selectors (out of scope). See Q11. |
| TC21 | AC6 | positive | `aws cloudtrail get-trail-status`. | `IsLogging: true`; `LatestDeliveryError` and `LatestDigestDeliveryError` empty; `LatestDeliveryTime` within the last 2 hours. |
| TC22 | AC6 | positive | `describe-trails --include-shadow-trails` and `get-trail-status` in another region (`us-west-2`, and `eu-west-1`). | The organization trail appears with `HomeRegion: us-east-1` and is logging: all regions are covered. |
| TC23 | AC6, AC13 | negative | Same trail record. | No `CloudWatchLogsLogGroupArn`, no `SnsTopicARN`, no `KmsKeyId` (CloudWatch Logs delivery and customer-managed keys are out of scope and cost money). No Insights selectors. |
| TC24 | AC6, AC13 | boundary | `describe-trails --include-shadow-trails` in the management account. | Exactly one organization trail. A second organization trail (a second billed copy of management events) is FAIL. |
| TC25 | AC6 | boundary | Stubbed responses: `IsMultiRegionTrail: false`; validation off; `ReadWriteType: WriteOnly` or `ReadOnly`; `IsLogging: false`; `IsOrganizationTrail: false`. | AC6 prints FAIL in each. |
| TC26 | AC7 | positive | ABC Bank admin: `aws s3api create-bucket` for `fnd4-audit-test-<random>` in `us-east-1` (tagged with the cost tags), then `delete-bucket`. Management admin polls the trail bucket under the ABC Bank account's CloudTrail prefix for today's date, every minute, for up to 30 minutes, reading log files and searching for the bucket name. | A `CreateBucket` and a `DeleteBucket` event for that bucket, with `recipientAccountId` = ABC Bank, found within 30 minutes of the delete. |
| TC27 | AC7 | positive | Same events. | `userIdentity.arn` is the ABC Bank administrator Identity Center role (`AWSReservedSSO_...`) session: the trail shows who did it. |
| TC28 | AC7 | negative | Cleanup: after the run (and on any exit, including errors and interrupt), ABC Bank admin `aws s3api head-bucket` on the test bucket. | 404 / Not Found. A test bucket left behind is FAIL. |
| TC29 | AC7 | boundary | Events first seen after 30 minutes, or only one of the two events seen. | AC7 prints FAIL with the elapsed time. Exactly 30:00 counts as within. |
| TC30 | AC6 (req 5) | positive | The script's own read calls (`aws s3api list-buckets`) from the management, ABC Bank and Offers Platform admin profiles; poll the trail bucket under each account's prefix for up to 30 minutes. | A `ListBuckets` event (a read management event) for each of the three accounts. Proves all three accounts and read events are recorded. |
| TC31 | AC8 | positive | `get-trail-status` `StartLoggingTime` at least 3 hours ago; `aws cloudtrail validate-logs --trail-arn <org trail> --start-time <start of the clock hour that ended at least one full hour ago> --end-time <end of that hour> --account-id <account id>`, run once for each of the management, ABC Bank and Offers Platform accounts. Revision 4: the window moved back one hour because the digest for an hour arrives about 18 minutes into the next hour. Revision 3: `--account-id` is required for every account, the management account included, because the CLI rejects `validate-logs` on an organization trail without it. | Exit 0; output reports all digest files and all log files valid, with 0 invalid and 0 missing; at least one digest file and one log file validated. |
| TC32 | AC8 | boundary | `StartLoggingTime` less than 3 hours ago (Revision 4; was 2 hours). | AC8 prints MANUAL "rerun after <time>", not PASS. See Q9. |
| TC33 | AC8 | boundary | Stubbed outputs: "0/0 digest files valid"; "1 digest file INVALID"; a log file reported missing. | AC8 prints FAIL. Zero files validated is never PASS. |
| TC34 | AC9 | positive | Management admin, trail bucket: `get-bucket-versioning`. | `Status: Enabled`. |
| TC35 | AC9 | positive | `get-public-access-block`; `get-bucket-policy-status`; `get-bucket-acl`; `get-bucket-policy`. | All four public access block settings `true`; `IsPublic: false`; no ACL grant to AllUsers or AuthenticatedUsers; no policy statement allows `Principal: "*"` without a condition limiting it to CloudTrail. |
| TC36 | AC9 | positive | `get-bucket-encryption`. | Default encryption `AES256` (S3-managed). `aws:kms` or `aws:kms:dsse` is FAIL (customer-managed KMS is out of scope and has a cost). |
| TC37 | AC9 | positive | `get-bucket-lifecycle-configuration`. | Enabled rule(s) applying to the whole bucket (empty filter or prefix, so `legacy/` is included): `Expiration.Days: 90` for current objects and `NoncurrentVersionExpiration.NoncurrentDays: 30`. |
| TC38 | AC9 (req 6, review Q4) | positive | Same lifecycle configuration. | An enabled rule with `Expiration.ExpiredObjectDeleteMarker: true` (or equivalent) removes expired delete markers. Assumption, see Q4. |
| TC39 | AC9 | boundary | Stubbed configurations: expiration 89 or 91 days; noncurrent 29 or 31 days; rule `Disabled`; rule filtered to `AWSLogs/` only (so `legacy/` never expires); no noncurrent rule; versioning `Suspended`; one public access block setting `false`. | AC9 prints FAIL in each. |
| TC40 | AC9 | positive | `get-bucket-location` and `aws s3api list-buckets` with the management admin. | Bucket is in `us-east-1` and owned by the management account. |
| TC41 | AC10 | positive | ABC Bank admin, `us-east-1`: `aws cloudtrail describe-trails --include-shadow-trails`. | The organization trail is listed with `IsOrganizationTrail: true`, `HomeRegion: us-east-1`, and a `TrailARN` whose account is the management account. |
| TC42 | AC10 | negative | ABC Bank admin: `aws budgets describe-budgets --account-id <ABC Bank>`. | No budget with the organization budget's name or definition. Empty list or `NotFoundException` is PASS; `AccessDenied` or any other error is FAIL (inconclusive). See Q12. |
| TC43 | AC10 | positive | TC41 and TC42 with the Offers Platform admin profile. | Same results: the trail is visible and owned by the management account; the organization budget is not in Offers Platform (budgets kept under requirement 7 are allowed). |
| TC44 | AC10 (req 6, review Q4) | negative | ABC Bank admin: `aws cloudtrail update-trail --name <org trail ARN> --enable-log-file-validation` (a no-op: same value as today). Afterwards, management admin repeats TC19 and TC21. | The call fails (any error); the trail is unchanged and still logging. Assumption, see Q4. |
| TC45 | AC10 (req 6, review Q4) | negative | `aws iam simulate-principal-policy` for the ABC Bank and Offers Platform administrator roles, with the trail bucket policy as resource policy and the management account as resource owner: `s3:DeleteObject`, `s3:DeleteObjectVersion`, `s3:PutObject`, `s3:PutBucketPolicy`, `s3:PutLifecycleConfiguration`, `s3:PutBucketVersioning`, `s3:GetObject` on the trail bucket. | All denied. Also real read-only calls from ABC Bank admin, `list-objects-v2` and `get-bucket-lifecycle-configuration` on the bucket: `AccessDenied`. |
| TC46 | AC10 (req 6) | regression | Management admin: `aws sso-admin list-account-assignments` for the management account. | Only the Administrator permission set is assigned there, so it is the only Identity Center role that can change the budget, monitor, trail or bucket. |
| TC47 | AC11 | positive | Offers Platform admin: `aws cloudtrail describe-trails` (no shadow trails) in every enabled region (`aws ec2 describe-regions`). For each trail owned by Offers Platform: `get-event-selectors`, `get-insight-selectors`. | No trail exists that records only management events (no data events, no Insights) and has no `CloudWatchLogsLogGroupArn` and no `SnsTopicARN`. A trail that is only stopped (not deleted) still counts as existing and is FAIL. |
| TC48 | AC11 | positive | `README.md` section for the Offers Platform findings. | Lists trails, budgets and anomaly monitors found in Offers Platform, each with what was done (removed, kept with the reason, or "none found" for a kind with nothing). |
| TC49 | AC11 | positive | Compare `op-trails.json`, `op-budgets.json`, `op-anomaly-monitors.json` (baseline) with `README.md`. | Every baseline item appears in README by name with an action. README lists nothing absent from the baseline. Baseline missing is FAIL. |
| TC50 | AC11 | regression | Compare baseline budgets, anomaly monitors and anomaly subscriptions in Offers Platform with live (`describe-budgets`, `get-anomaly-monitors`, `get-anomaly-subscriptions`). | All still exist, unchanged (requirement 7: keep any budget or monitor). |
| TC51 | AC11 | negative | For each baseline Offers Platform trail that records anything beyond management events, or has a CloudWatch Logs or SNS destination, or whose bucket is read (TC54's checks): live `describe-trails` and `get-trail-status`. | Still exists, unchanged, logging as before, and is listed in README as kept. Removing such a trail is FAIL. |
| TC52 | AC11 | positive | Each trail kept under requirement 7. | README states its monthly cost, and that cost is included in the AC13 figure (MANUAL check against the PR). No kept trail: nothing to check. |
| TC53 | AC11 (review Q5) | negative | Scan `README.md` and the lines the committed diff adds in non-test, non-docs files (`tests/`, `docs/` and lock files are not scanned; `README.md` is) for 12-digit numbers, email addresses, and ARNs or bucket names containing an account ID. The `example.com`, `example.net` and `example.org` placeholder exception applies per address, not per line: placeholder addresses are removed first, and a line still holding a 12-digit number or another email address is flagged (owner ruling, Nov 22). | None found; commands use placeholders (for example `<offers-platform-account-id>`). Assumption, see Q5. |
| TC54 | AC11 (Nov 22 Q3 step 1) | negative | For each removed trail's old bucket (Offers Platform admin, read-only): `get-bucket-notification-configuration`; `s3control list-access-points --bucket`; `get-bucket-replication`; `get-bucket-policy` and `get-bucket-acl`; `aws glue get-tables` for every database (and `athena list-table-metadata` where used), looking for a location under the bucket. | No event or EventBridge notifications; `ReplicationConfigurationNotFoundError`; no access points; policy and ACL let only the CloudTrail service write and only the Offers Platform account read; no Glue or Athena table points at it. Any hit is FAIL (the trail should have been kept). |
| TC55 | AC11 (Nov 22 Q3 step 5) | regression | Offers Platform admin: `head-bucket` on each removed trail's old bucket; count its objects under the old trail's prefix. | Bucket still exists; its object count is not lower than at the copy (nothing deleted). |
| TC56 | AC11 (Nov 22 Q3 steps 2 and 3) | positive | List keys under the old trail's prefix in the old bucket (Offers Platform admin) and under `legacy/offers-platform-account-trail/` in the trail bucket (management admin), with pagination. | Object counts are equal, and the key sets match: for every source key `K` there is `legacy/offers-platform-account-trail/K` (key structure kept). Both log files and `CloudTrail-Digest` files are present in the copy, with equal counts of each. |
| TC57 | AC11 (Nov 22 Q3 step 2) | positive | `aws s3api get-object-tagging` on every object under `legacy/offers-platform-account-trail/`. | Every object has the tag `source = offers-platform-account-trail`. |
| TC58 | AC11 (Nov 22 Q3) | boundary | Stubbed listings: counts differ by one; equal counts but one key renamed; digest files missing; one object without the tag or with `source = offers-platform`. | AC11 prints FAIL in each. |
| TC59 | AC11 (Nov 22 Q3, review Q3) | boundary | No trail was removed (none found, or all kept). | `legacy/offers-platform-account-trail/` is empty and AC11's copy checks report "not applicable" and count as passed. Objects under the prefix when no trail was removed is FAIL. Assumption, see Q3. |
| TC60 | AC11 (Nov 22 Q3 step 4) | positive | `README.md`. | Contains steps 1 to 4 in order with their commands: the bucket reader checks, the copy (download with the Offers Platform admin, upload with the management admin, tag `source = offers-platform-account-trail`, prefix `legacy/offers-platform-account-trail/`), the count check, and `aws cloudtrail delete-trail`; says the old bucket is kept. |
| TC61 | AC11, AC14 (Nov 22 Q3 step 4) | negative | `terraform state list` and `terraform show -json` in `guardrails/`; grep `guardrails/*.tf` for provider aliases. | No Offers Platform trail resource in state; every resource ARN in state is in the management account; no provider configured for a member account. The deletion was manual, not Terraform. |
| TC62 | AC12 | positive | Read tags: `aws cloudtrail list-tags` (trail), `aws s3api get-bucket-tagging` (trail bucket), `aws budgets list-tags-for-resource` (budget ARN), `aws ce list-tags-for-resource` (monitor ARN). Revision 5: also `aws sns list-tags-for-resource` on the alert topic (TC76). Cross-check the resource list with `terraform state list` in `guardrails/`. | Each has the four cost tags with the exact values. The imported monitor (TC14) has them too. |
| TC63 | AC12 | boundary | Stubbed tag sets: one tag missing; `environment=prod`; key `Owner`; extra unrelated tags present. | FAIL for the first three; extra tags alone are PASS. |
| TC64 | AC13 | positive (MANUAL) | Script prints MANUAL: check the PR states the expected monthly cost. Supporting evidence printed to stderr: current trail bucket size and object count (`aws s3 ls --summarize --recursive`, or CloudWatch `BucketSizeBytes`), the legacy prefix size, and the TC23/TC24 results. | PR states a figure under $2 per month, covering S3 storage for about 120 days with versioning, PUT requests, the budget, anomaly detection, any kept Offers Platform trail and the stored legacy copies. Revision 5: it also covers the SNS topic and its email deliveries (TC86). |
| TC65 | AC13 | boundary | A stated figure of exactly $2.00, or a figure that leaves out a kept trail or the legacy copy storage. | Not accepted (the story says "under $2"). See Q2. |
| TC66 | AC14 | positive | `terraform plan -detailed-exitcode -input=false` in `guardrails/`. | Exit 0. Exit 1 or 2 is FAIL. |
| TC67 | AC14 | positive | `terraform fmt -check -recursive`; `terraform validate` in `guardrails/`; `make test`; `make lint`. | All exit 0; `make test` validates `guardrails/` (it is in the Makefile's list of roots). |
| TC68 | – | regression | `terraform plan -detailed-exitcode` in `bootstrap/` and `organization/`. | Exit 0: FND-4 did not change the earlier roots. `guardrails/` uses its own state key, different from theirs. Printed as line `REG-TC68`. |
| TC69 | – | regression | `aws organizations list-aws-service-access-for-organization`; ABC Bank engineering profile `aws ce get-cost-and-usage` for the last 7 days. | `cloudtrail.amazonaws.com` still has trusted access; the member account still sees its own costs. Printed as line `REG-TC69`. |
| TC70 | – | regression | `aws organizations list-policies --filter SERVICE_CONTROL_POLICY` and `list-policies-for-target` on the root and each account; `aws sso-admin list-permission-sets` and `list-account-assignments` for all three accounts. | No new SCP (only `FullAWSAccess` if SCPs are enabled); the Administrator assignment still exists in all three accounts; permission sets unchanged in number and name. Printed as line `REG-TC70`. |
| TC71 | – | regression | `aws iam list-users` in the management and ABC Bank accounts; `aws iam list-access-keys`. | No IAM users and no access keys. Printed as line `REG-TC71`. |
| TC72 | – | regression | Repo hygiene: `git ls-files`; grep `guardrails/`. | No tracked `*.tfvars` except `example.tfvars` (which exists in `guardrails/` with placeholder email); no state or credentials; no 12-digit account IDs or email addresses in `.tf` files outside variable defaults; provider pinned to a version range; region `us-east-1`; every variable and output has a description. Printed as line `REG-TC72`. |
| TC73 | – | regression (MANUAL) | Run `tests/FND-3.sh` after FND-4 is applied. | No line that was PASS in the FND-3 PR evidence is now FAIL. |
| TC74 | – | regression | Run `tests/FND-4.sh` with one profile deliberately missing, and once with the baseline directory pointing at an empty path. | `set -euo pipefail`; exactly one PASS, FAIL or MANUAL line for each of AC1 to AC14 in order, then `REG-TC68` to `REG-TC72`; affected lines FAIL rather than aborting; exit 1 if any line is FAIL; the engineer's email never appears in output; the AC7 test bucket and scratch files are gone afterwards. |
| TC75 | AC1 (Round 2) | positive | Management admin, `us-east-1`: take the topic ARN from TC81's SNS subscriber, then run `aws sns get-topic-attributes`. Cross-check against `terraform state list` in `guardrails/`. | The topic exists. Its ARN region is `us-east-1` and its account is the management account. It is a standard topic, not FIFO (`FifoTopic` absent or `false`), because Budgets cannot publish to FIFO. It is in Terraform state. All three notifications point to the same single topic. Encryption: `KmsMasterKeyId` is absent. `alias/aws/sns` is FAIL, because Budgets cannot use the AWS-managed key. A customer-managed key is FAIL unless the owner accepts it and its cost (Q19; Revision 5 gate: not accepted, so any key is FAIL). |
| TC76 | AC12 (Round 2) | positive | `aws sns list-tags-for-resource --resource-arn <topic>`. | The four cost tags with the exact values. Extra tags alone are PASS. Missing, wrong-valued or wrong-cased tags are FAIL (same rules as TC63). |
| TC77 | AC1 (Round 2) | positive | `get-topic-attributes`; parse `Policy`. | Every statement is `Effect: Allow` and is one of two kinds. (a) The Budgets statement: `Principal: {"Service": "budgets.amazonaws.com"}`, action `SNS:Publish` only, resource the topic ARN, and a condition scoping it to the management account. That condition is `aws:SourceAccount` equal to the management account, `aws:SourceArn` matching `arn:aws:budgets::<mgmt>:*` (or the budget's ARN), or both. (b) The owner statement: principal the management account only (`arn:aws:iam::<mgmt>:root` or the account ID). No `Principal: "*"` or `{"AWS": "*"}`, even with an `AWS:SourceOwner` condition (Q18). No other account, IAM user or role principal. No other service principal, except `costalerts.amazonaws.com` under TC90. No action grants `SNS:Subscribe` or `SNS:Publish` to anything outside (a) and (b). `get-topic-attributes` `Owner` is the management account. |
| TC78 | AC1 (Round 2) | boundary | Stubbed policies: Budgets statement without any source condition; `aws:SourceAccount` set to another account ID; `SNS:*` for Budgets; Budgets resource `*`; `Principal: "*"` with no condition; `{"AWS": "*"}` with `AWS:SourceOwner` (the console default); an ABC Bank account principal; `events.amazonaws.com` as an extra service principal; a statement allowing `SNS:Subscribe` to `*`; no Budgets statement at all. | AC1 prints FAIL in every case. A policy with only (a) and (b) is PASS. |
| TC79 | AC1 (Round 2) | positive | `aws sns list-subscriptions-by-topic --topic-arn <topic>`; `aws sns get-subscription-attributes` on each confirmed subscription. | Exactly one subscription. `Protocol: email`, and `Endpoint` equals the engineer's email (compared, never printed). Confirmed: `SubscriptionArn` is a real ARN, not `PendingConfirmation`, and `PendingConfirmation: false`. Its `Owner` is the management account. No other subscriptions on the topic: no other address, and no `email-json`, `https`, `sqs`, `lambda` or `sms`. A leftover subscription to the previous alert address is FAIL. Revision 5 gate: `ConfirmationWasAuthenticated` is printed to stderr and never fails the line. |
| TC80 | AC1 (Round 2) | boundary (MANUAL) | Same listing; the only subscription is to the engineer's email but its `SubscriptionArn` is `PendingConfirmation`. Also the stubbed version of this case. | AC1 prints MANUAL, not FAIL, if every other AC1 check passes (Revision 5 gate, conflict 2: on AC1, not AC3). The message says: "open the AWS Notifications 'Subscription Confirmation' email sent to <masked address> (check spam) and confirm it (the owner's chosen way: `aws sns confirm-subscription` with the link's token and `--authenticate-on-unsubscribe true`; clicking 'Confirm subscription' also works). The link expires after 3 days. If it has expired, re-create the subscription through Terraform and confirm the new email. Then rerun." If the subscription is missing entirely, AC1 prints FAIL and the message names the same re-create step. A pending subscription to an address other than the engineer's is FAIL. |
| TC81 | AC1 (Round 2) | positive | For each of the three notifications (50, 80, 100, all `ACTUAL`): `describe-subscribers-for-notification`. | Each has a `SubscriptionType: SNS` subscriber whose `Address` is exactly TC75's topic ARN. The rest of the subscriber set follows TC03 (Revision 5 gate: the direct email subscriber is required as well, Q16). |
| TC82 | AC1 (Round 2) | boundary | Stubbed subscriber sets: SNS missing on one of the three notifications; SNS address a different topic, a topic in another region, or a topic in ABC Bank; two SNS subscribers on one notification; EMAIL-only on all three (the pre-Revision 5 state); direct email on two notifications but not the third; SNS only with no direct email (Revision 5 gate, Q16); EMAIL with a different address; a `FORECASTED` notification carrying the SNS subscriber in place of an `ACTUAL` one. | AC1 prints FAIL in every case. |
| TC83 | AC1, AC3 (Round 2) | positive (MANUAL) | Owner step, after TC79 is Confirmed: with the management admin Identity Center session (no access keys), run `aws sns publish --topic-arn <topic> --subject "FND-4 alert path test" --message "<UTC time>"`. The script does not publish. It prints MANUAL with this instruction. | The command returns a `MessageId`. The email arrives in the alert inbox from AWS Notifications. The PR has a screenshot (address masked) with the UTC time, and the `MessageId`. |
| TC84 | AC1, AC3 (Round 2) | positive | Management admin: `aws cloudwatch get-metric-statistics` (namespace `AWS/SNS`, dimension `TopicName`) for `NumberOfMessagesPublished`, `NumberOfNotificationsDelivered` and `NumberOfNotificationsFailed`, summed over the last 14 days. Printed to stderr as evidence. | `NumberOfNotificationsFailed` is 0 (any failure is FAIL on AC1, naming the metric; Revision 5 gate, conflict 3). Once the owner reports TC83 done (`FND4_TEST_PUBLISH_AT` set), `NumberOfNotificationsDelivered` is at least 1. Zero delivered with no test publish yet is MANUAL, pointing to TC83. A delivered count shows SNS handed the message to email, not that it reached the inbox; the screenshot covers that. |
| TC85 | AC3 (Round 2) | positive (MANUAL) | Owner, after the December 1 budget reset, with TC79 Confirmed and TC83 done: month-to-date spend above $0.00 (TC10 still applies, so MANUAL "wait" on a $0.00 day), then the $0.01 procedure from TC09. The script reads TC84's `NumberOfMessagesPublished` in the window from the $0.01 apply time to now (the owner supplies `FND4_AC3_APPLY_TIME`, or the script prints the counts per day). | At least one message published to the topic after the apply time, beyond the TC83 test, and `NumberOfNotificationsFailed` still 0. The alert email arrives within 24 hours from AWS Notifications (SNS sender, with an SNS unsubscribe footer) and names the budget. The limit is then reset and TC11 passes. PR evidence: a screenshot (address masked), apply and arrival times, and the metric counts. The budget keeps its direct email subscriber (Q16), so the PR also records whether that email arrived. It does not decide AC3 (Q20, Revision 5 gate conflict 4). Script prints MANUAL. With `FND4_AC3_APPLY_TIME` set, fewer messages than needed published in the 24 hours after the apply, once those 24 hours have passed, is FAIL. |
| TC86 | AC13 (Round 2) | positive (MANUAL) | PR cost figure; supporting evidence on stderr: TC84's `NumberOfNotificationsDelivered` for the current month, and TC75's `KmsMasterKeyId`. | PR has an SNS line: a standard topic, email deliveries within the free tier (1,000 email notifications and 1 million publishes per month), expected volume a handful of budget alerts and test messages, $0.00 per month. If a customer-managed KMS key is used (Q19), its about $1 per month is in the total. The total stays under $2 (TC65). A PR figure with no SNS line is not accepted. |
| TC87 | AC10 (Round 2) | negative | `aws iam simulate-principal-policy` for the ABC Bank and Offers Platform administrator roles, with the topic policy as resource policy and the management account as resource owner, for `sns:Publish`, `sns:Subscribe`, `sns:SetTopicAttributes`, `sns:AddPermission`, `sns:DeleteTopic` and `sns:Unsubscribe` on the topic. Also a real read-only call from ABC Bank admin: `aws sns get-topic-attributes --topic-arn <topic>`. | All simulated actions are denied. The real call returns `AuthorizationError`. No test publishes or subscribes from a member account. |
| TC88 | – (Round 2) | regression | ABC Bank and Offers Platform admin, `us-east-1`: `aws resourcegroupstaggingapi get-resources --resource-type-filters sns:topic --tag-filters Key=data-product,Values=aws-foundations`, and `aws sns list-topics` filtered by the alert topic's name. `terraform show -json` in `guardrails/`: the account and region of every SNS resource. | No FND-4 topic or subscription in either member account. Every SNS resource in state is in the management account and `us-east-1`. Rolls into TC61 (AC11, AC14). |
| TC89 | – (Round 2) | regression | TC71 run in the management and ABC Bank accounts (Revision 5 gate, conflict 1: the Offers Platform IAM user and keys recorded by FND-3 are out of scope). Also: the topic policy and subscription (`SubscriptionPrincipal`) name no `arn:aws:iam::*:user/` principal; `git ls-files` and `guardrails/*.tf` contain no access key IDs (`AKIA`/`ASIA` followed by 16 characters). | No IAM users, no access keys, no IAM-user principals. TC83's publish uses the Identity Center session. Printed in `REG-TC71`. |
| TC90 | AC4 (Round 2) | regression | Anomaly subscription after the SNS change: re-run TC13, TC15 and TC16. Read the topic policy (TC77) for `costalerts.amazonaws.com`. | Revision 5 gate (Q17): the anomaly subscription stays on direct email, so only the first branch applies. **If the anomaly subscription stays on direct email (the story's AC4 as written):** TC13 unchanged (`DAILY`, one `EMAIL` subscriber equal to the engineer's email, $10), and the topic policy does not allow `costalerts.amazonaws.com` (FAIL if it does: nothing else may publish). **If the owner moves it to SNS (Q17):** AC4 is first amended in the story. TC13 then expects `Frequency: IMMEDIATE`, one `SNS` subscriber equal to TC75's topic, the same $10 threshold. TC77 accepts a `costalerts.amazonaws.com` statement with `SNS:Publish` only, scoped to the management account like (a), and TC16's "subscriber `SNS`" and "`IMMEDIATE`" items no longer fail. Without an amended AC4, the SNS form is FAIL. |
| TC91 | AC2, AC14 (Round 2) | regression | TC05's `working` plan and TC66's plan, inspecting the SNS topic, topic policy and subscription. Run TC66 again after the owner confirms the subscription, and after an `alert_email` change has been applied. | In the `working` plan, the SNS resources are `no-op`; the budget stays the only change. TC66 exits 0 both before and after confirmation: confirming does not leave a permanent diff. After an `alert_email` change and apply, the plan exits 0 and TC79 shows only the new address (pending or confirmed). |
| TC92 | – (Round 2) | regression | TC74 output scan, extended: run the script and grep its stdout and stderr for the engineer's email, the subscription endpoint, the topic and subscription ARNs' 12-digit account ID, and the subscription ID. Check `README.md`, `guardrails/example.tfvars` and the repo diff with TC53 and TC72. | None appear unmasked. Topic and subscription ARNs print with `<account-id>`. The repo has no alert address (the new address lives only in the untracked `.tfvars`); `example.tfvars` still shows a placeholder. Printed in `REG-TC72`. |

Types: positive, negative, boundary, regression.

## Acceptance criteria coverage
| AC # | Criterion | Cases |
|------|-----------|-------|
| AC1 | One monthly $100 cost budget, alerts at 50/80/100% actual to the engineer (Revision 5: through the SNS topic, its policy and confirmed email subscription) | TC01, TC02, TC03, TC04, TC75, TC77, TC78, TC79, TC80, TC81, TC82, TC83, TC84 |
| AC2 | `working` posture plans only a $300 limit change; `lean` returns $100 | TC05, TC06, TC07, TC08, TC91 |
| AC3 | Test alert at $0.01 reaches the inbox through SNS, then reset with no plan changes (MANUAL) | TC09, TC10, TC11, TC83, TC84, TC85 |
| AC4 | Service monitor; daily email subscription at $10 (and the monitor-import decision) | TC12, TC13, TC14, TC15, TC16, TC90 |
| AC5 | Four cost-allocation tags active | TC17, TC18 |
| AC6 | Organization trail, all regions, validation on, read and write management events, logging | TC19, TC20, TC21, TC22, TC23, TC24, TC25, TC30 |
| AC7 | ABC Bank test bucket create and delete appear in the trail bucket within 30 minutes; bucket deleted | TC26, TC27, TC28, TC29 |
| AC8 | `validate-logs` for the hour that ended at least an hour ago reports valid files | TC31, TC32, TC33 |
| AC9 | Trail bucket: versioning, public block, encryption, 90-day and 30-day lifecycle (plus delete markers) | TC34, TC35, TC36, TC37, TC38, TC39, TC40 |
| AC10 | From ABC Bank: trail visible and owned by management; no organization budget there (plus member cannot change trail or bucket, or use the alert topic) | TC41, TC42, TC43, TC44, TC45, TC46, TC87 |
| AC11 | README lists Offers Platform findings; no management-only trail left there (plus the Nov 22 Q3 removal and copy procedure) | TC47, TC48, TC49, TC50, TC51, TC52, TC53, TC54, TC55, TC56, TC57, TC58, TC59, TC60, TC61, TC88 |
| AC12 | Trail, bucket, budget, monitor (and, Revision 5, the alert topic) carry the four cost tags | TC62, TC63, TC76 |
| AC13 | PR records expected monthly cost under $2, SNS included (MANUAL) | TC23, TC24, TC64, TC65, TC86 |
| AC14 | No plan changes in `guardrails/`; fmt and validate pass | TC61, TC66, TC67, TC88, TC91 |
| – | Regression: earlier roots, trusted access and member Cost Explorer, no SCP or Identity Center change, no IAM users, repo hygiene, FND-3 checks, script behaviour; no SNS resources in member accounts, no IAM users or keys in any account, no alert address in output or repo | TC68, TC69, TC70, TC71, TC72, TC73, TC74, TC88, TC89, TC92 |

## Questions for the story

The five open questions from the story review (round 2) are known gaps. For
each, the plan states the assumption it tests against; the owner can change
it at the design gate.

- **Q1 (story review): existing anomaly monitors and subscriptions in the management account.** Interim assumption (design feedback round 1, conflict 2; owner to confirm at the gate): exactly one SERVICE monitor and exactly one subscription on it, the story's own (daily, $10, engineer's email), whether an existing one was imported and changed or replaced. A second SERVICE monitor (TC12, TC14) or a second subscription on the service monitor (TC15) is FAIL. Other monitors and subscriptions are listed in the PR and left alone, in line with requirement 7's "keep"; the tests check they are unchanged against the baseline. If the owner decides differently at the gate, TC12, TC14 and TC15 change to match.
- **Q2 (story review): cost over $2.** Assumption tested: $2 per month is a hard limit on the recurring total, which includes any trail kept in Offers Platform and the storage of the copied legacy logs. One-time copy request charges are reported separately in the PR and not counted. A total of $2.00 or more is not accepted (TC64, TC65); the implementer stops and brings it to the owner.
- **Q3 (story review): no criterion for the legacy copy.** Assumption tested: the Nov 22 Q3 procedure counts toward AC11's PASS (TC54 to TC61). If no trail was removed, the copy checks are "not applicable" and count as passed, and the legacy prefix must be empty (TC59).
- **Q4 (story review): no criterion for requirement 6.** Assumption tested: the delete-marker lifecycle rule counts toward AC9 (TC38), and the "member accounts cannot change the trail or the bucket" checks count toward AC10 (TC44, TC45, TC46). They test today's permissions only; no bucket-policy deny is expected (Nov 22 Q2 decision). The trail check is a no-op `update-trail` call, never `stop-logging` or `delete-trail`, so a wrong success changes nothing. Resolved for TC44 (design feedback round 1, item 1): the owner chose the no-op `update-trail` call; no test calls `stop-logging` or `delete-trail`.
- **Q5 (story review): what the public README may record.** Assumption tested: FND-3's README redaction rule applies. Trail, budget and monitor names may appear; account IDs, email addresses, and ARNs or bucket names containing an account ID are replaced with placeholders, including in the copy and delete commands (TC53). TC49 and TC60 compare names and command shapes, not IDs.

Questions raised by this plan:

- **Q6: baseline for requirement 7 and the import decision.** Resolved (design feedback round 1, item 4): the implementer takes the read-only snapshot before the `guardrails/` apply, in `${FND4_BASELINE_DIR:-$HOME/.fnd-4-baseline}` outside the repo, with the files named in the notes above. TC14, TC15, TC49, TC50 and TC51 read it; a missing baseline is FAIL.
- **Q7: how AC3 sets $0.01 "through Terraform".** The plan assumes a temporary variable override (`-var` or an untracked `.tfvars` entry), not a committed code change, so the reset leaves no diff and the plan shows no changes. Is that right?
- **Q8: who runs AC3, and when.** Resolved (design feedback round 1, conflict 7): AC3 is an owner step; the script only reports MANUAL (TC09, TC10), and TC11 checks the reset.
- **Q9: AC8 before three hours.** If the script runs less than three hours (Revision 4; was two) after logging starts, the plan prints MANUAL "rerun later" rather than FAIL (TC32). Acceptable?
- **Q10: posture values.** Resolved (design feedback round 1, item 3): the values are lowercase `lean` and `working`; anything else, including `Heavy`, an empty string and `Working`, is rejected by the variable (TC08).
- **Q11: "read and write management events".** Does excluding management event sources (for example KMS or RDS Data API events, often excluded to cut volume) still meet AC6? The plan assumes no exclusions (TC20).
- **Q12: AC10 "no organization budget" in ABC Bank.** ABC Bank stories may later add budgets of their own. The plan checks only that no budget with the organization budget's name or definition exists there (TC42). Is that the intended reading?
- **Q13: AC7's test bucket.** Resolved (design feedback round 1, conflict 7): the name is `fnd4-audit-test-<random>`; it is tagged with the four cost tags and deleted in a `trap` (TC26, TC28).
- **Q14: the anomaly subscription's tags.** AC12 names the trail, bucket, budget and monitor. The subscription is also taggable. Must it carry the cost tags? The plan does not require it.
- **Q15: legacy copies and validation.** CloudTrail digest files refer to their original bucket and keys, so `validate-logs` most likely cannot validate the copies under `legacy/`. The plan does not validate them (AC8 uses the trail's own logs only). The owner should confirm the copies are kept for history, not as tamper-evident records; the originals stay in the old bucket.

Questions raised by Revision 5 (SNS topic for budget alerts):

- **Q16: Does the budget keep its direct email subscriber?** The owner left this open. TC03, TC81 and TC82 accept either form: SNS only, or SNS plus direct email to the engineer. The form must be the same on all three notifications. With SNS only, AC1's "each with the engineer's email as subscriber" is read as "the engineer's email is reached through the topic's confirmed subscription" (TC79). Is that reading acceptable, or should AC1's wording be amended? Once the owner decides, TC03 can be tightened to the one chosen form.
  **Answered (Revision 5 gate):** keep both. TC03, TC81 and TC82 require the SNS and the direct email subscriber on all three notifications; AC1's wording holds as written.
- **Q17: Does the anomaly subscription move to SNS?** The plan assumes it stays on direct DAILY email, because that is what AC4 says (TC13, TC16, TC90). Anomaly SNS subscriptions need `IMMEDIATE` frequency, which contradicts the story's "daily email summary". Moving it needs an amended AC4. Until then the SNS form is FAIL, and so is a `costalerts.amazonaws.com` statement in the topic policy.
  **Answered (Revision 5 gate):** it stays on DAILY direct email. TC13 and TC16 are unchanged; TC90's first branch applies.
- **Q18: What form does the "usual owner statement" take?** The console's default owner statement is `Principal: {"AWS": "*"}` with an `AWS:SourceOwner` condition. The brief for this revision says no wildcard principals, so TC77 and TC78 fail it and require the management account as the named principal. Does the owner accept that, or is the conditioned wildcard allowed?
  **Answered (Revision 5 gate):** the design's explicit management-account principal, with no `*` principal. TC77 and TC78 stand.
- **Q19: Topic encryption.** As I understand AWS's documentation, Budgets can publish to an encrypted topic only with a customer-managed KMS key whose policy grants `budgets.amazonaws.com`. The AWS-managed `alias/aws/sns` key's policy cannot be changed. TC75 therefore expects no SSE: `alias/aws/sns` is FAIL, and a customer-managed key (about $1 per month, counted in AC13) is FAIL unless the owner accepts it. The architect should confirm the AWS behaviour. The owner should confirm that an unencrypted topic is acceptable for budget alert content.
  **Answered (Revision 5 gate):** no encryption, as in the design. Any `KmsMasterKeyId` is FAIL (TC75).
- **Q20: What counts as AC3 evidence if direct email is kept?** The plan requires the alert to arrive through SNS (TC85). The direct email's arrival is recorded but does not decide AC3, since it already failed in November with no way to debug it. Is that right? Also, must the $0.01 test wait for the December 1 reset? Budgets alerts once per threshold per period, and all three thresholds already went into ALARM in November. On December 1, month-to-date spend may be $0.00 for a while, so TC10 prints "wait" first.
  **Answered (Revision 5 gate, conflict 4):** only the alert arriving through SNS decides AC3; the direct email's arrival is recorded in the PR. The $0.01 test runs after the December 1 reset.
- **Q21: Should the story's criteria name the topic?** No AC mentions SNS. The plan reports the new checks on AC1, AC3, AC10, AC12 and AC13 under the owner's round-2 decision. Should the story be amended to say so explicitly (AC1 subscriber, AC3 evidence, AC12 tag list, AC13 cost items)?
  **Answered (Revision 5 gate):** story wording is left to the owner; design feedback round 2 is the record. The checks report on the existing lines as planned.
