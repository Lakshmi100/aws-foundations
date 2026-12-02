# SNS topic for the budget alerts (design 3.10). Standard topic, management
# account, us-east-1. No server-side encryption: Budgets cannot publish to a
# topic encrypted with aws/sns, and a customer-managed key is out of scope.
# The topic policy is managed only by aws_sns_topic_policy below, so the topic
# has no policy argument. Tags come from default_tags.
resource "aws_sns_topic" "budget_alerts" {
  name = var.budget_alerts_topic_name
}

# Exactly two statements: Budgets may publish (scoped to this account's
# budgets), and the management account's own principals may manage the topic.
# No "*" principal and nothing for another account.
data "aws_iam_policy_document" "budget_alerts_topic" {
  statement {
    sid       = "AllowBudgetsPublish"
    effect    = "Allow"
    actions   = ["SNS:Publish"]
    resources = [aws_sns_topic.budget_alerts.arn]

    principals {
      type        = "Service"
      identifiers = ["budgets.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.management_account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:${local.partition}:budgets::${local.management_account_id}:*"]
    }
  }

  statement {
    sid    = "AllowOwnerAccount"
    effect = "Allow"
    actions = [
      "SNS:GetTopicAttributes",
      "SNS:SetTopicAttributes",
      "SNS:AddPermission",
      "SNS:RemovePermission",
      "SNS:DeleteTopic",
      "SNS:Subscribe",
      "SNS:ListSubscriptionsByTopic",
      "SNS:Publish",
    ]
    resources = [aws_sns_topic.budget_alerts.arn]

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.management_account_id}:root"]
    }
  }
}

resource "aws_sns_topic_policy" "budget_alerts" {
  arn    = aws_sns_topic.budget_alerts.arn
  policy = data.aws_iam_policy_document.budget_alerts_topic.json
}

# The engineer's inbox. An email endpoint cannot confirm itself, so the apply
# does not wait: the subscription stays pending until the owner confirms it
# (README, "Test budget alert (AC3, owner)"). SNS deletes an unconfirmed
# subscription after 3 days; apply again to re-send the confirmation.
resource "aws_sns_topic_subscription" "budget_alerts_email" {
  topic_arn = aws_sns_topic.budget_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}
