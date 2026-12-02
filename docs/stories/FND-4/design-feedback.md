# Design feedback: FND-4

## Round 1 (2026-11-22)

Owner's decisions on the conflicts between design.md and test-plan.md:

1. **Member-account change check (req 6):** use the test plan's no-op `update-trail` call from ABC Bank (TC44). Do not call `stop-logging` or `delete-trail` from any test. Drop the design's real `stop-logging` check.
3. **Posture values:** "use posture values". The orchestrator reads this as the design's lowercase values `lean` and `working`. The test plan's cases use these values: TC05 uses `working`; TC08 checks that other values (`Heavy`, an empty string, `Working` with a capital) are rejected.
4. **Baseline snapshot:** the implementer takes the read-only snapshot before the guardrails apply, in `${FND4_BASELINE_DIR:-$HOME/.fnd-4-baseline}` outside the repo (test plan Q6). The design's step I1 produces the snapshot files the test plan names, as well as the redacted README inventory.
5. **Output lines:** use the test plan's format. There is one line per criterion, AC1 to AC14. Requirement-6 checks count toward AC9 and AC10, and the legacy copy checks toward AC11. Then come `REG-TC68` to `REG-TC72`. There are no `X-REQ6` or `X-LEGACY` lines.
6. **Checking the legacy copy:** use the test plan's more thorough version:
   - key sets match, not just counts;
   - digest files are present, with counts equal by type;
   - every copied object has the tag;
   - the old bucket's object count has not dropped.
   This is TC54–TC59.

Not addressed by the owner. These are left for the owner to confirm at the gate:
- **Conflict 2, other anomaly monitors and subscriptions:** the design leaves monitors and subscriptions not on the service monitor alone. The test plan fails on any second subscription and wants exactly one monitor. Interim assumption: the test plan fails only on a second service monitor or a second subscription on the service monitor. Others are listed in the PR and left alone, which matches design open question 7 and requirement 7's "keep".
- **Conflict 7, small items:**
  - the AC7 test bucket name: use the test plan's `fnd4-audit-test-<random>`;
  - AC3 is an owner step that the script reports as MANUAL.

## Round 2 (owner, 2026-11-30T23:53:17Z): SNS topic for budget alerts

**Why:** the AC3 test at $0.01 put all three budget thresholds (50/80/100%) into ALARM in November, but no email reached the alert inbox, including spam and promotions. Budgets' direct email has no delivery record and no way to send a test, so the failure could not be debugged. Changing the address alone would not show the path works.

**Decision:** add an SNS topic between the budget and the inbox, inside FND-4.
- The budget's three notifications publish to an SNS topic in the management account. The topic has an email subscription to `var.alert_email`.
- Goal: the alert path can be checked on demand. The subscription shows as Confirmed once the owner clicks the confirmation email; a test message can be sent with `aws sns publish`; `tests/FND-4.sh` can check the topic, its policy and the subscription.
- The topic policy lets only `budgets.amazonaws.com` publish, scoped to this account with aws:SourceAccount / aws:SourceArn where Budgets supports them, plus the usual owner statement. Nothing else may publish or subscribe.
- Tagged with the four cost tags. Cost stated per month (expected $0: SNS email free tier). Encryption: if SSE with the AWS-managed key would stop Budgets publishing, say so and choose accordingly.
- **Open for the architect to propose and the owner to confirm at the gate:** whether the budget keeps its direct email subscriber as well as the SNS one (redundancy) or uses SNS only; and whether the anomaly subscription stays on direct email (anomaly SNS needs IMMEDIATE frequency, and the story chose DAILY).
- AC3 evidence changes: the owner confirms the SNS subscription, sends one `aws sns publish` test and screenshots it, then the $0.01 test (December 1 reset) shows the alert arriving through SNS.
- The owner is switching `alert_email` to a new inbox in the untracked tfvars; nothing about the address goes in the repo.
- Constraints unchanged: least privilege, no IAM users or keys, nothing in member accounts, tags, no recurring cost without a monthly figure.

## Round 2 gate decisions (owner approved, 2026-12-01T00:18:59Z)

The owner approved design Revision 4 and test plan Revision 5 with the recommended answers:
- **Direct email (design #10, test plan Q16):** keep both, so the budget keeps its direct email subscriber as well as the SNS topic.
- **Anomaly subscription (design #11, Q17):** stays on daily direct email.
- **Confirm by CLI (design #12):** yes, confirm with `--authenticate-on-unsubscribe true`. The test reports `ConfirmationWasAuthenticated` but does not fail on it.
- **Owner statement (Q18):** the design's explicit management-account principal, with no `*` principal.
- **Encryption (Q19):** none, as in the design.
- **Story wording (Q21):** left to the owner. Design-feedback round 2 is the record.
- **Conflict 1:** TC89 covers the management account and ABC Bank only, like REG-TC71. The Offers Platform IAM user and keys recorded by FND-3 are out of scope.
- **Conflict 2:** a pending subscription is reported on AC1 (TC80), not AC3.
- **Conflict 3:** any `NumberOfNotificationsFailed` above 0 is FAIL on AC1 (TC84). The design's print-only line becomes this check.
- **Conflict 4 (Q20):** only the alert arriving through SNS decides AC3. Whether a direct email arrived is recorded in the PR.
