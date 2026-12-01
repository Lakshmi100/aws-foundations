# One monthly cost budget for the whole organization. In the management
# account an unfiltered budget covers the consolidated bill. Cost types are
# left at the AWS defaults (unblended). Each notification goes to the
# engineer's email directly and through the budget alert topic.
resource "aws_budgets_budget" "organization" {
  name         = var.budget_name
  budget_type  = "COST"
  time_unit    = "MONTHLY"
  limit_amount = format("%.2f", local.budget_limit)
  limit_unit   = "USD"

  dynamic "notification" {
    for_each = toset([50, 80, 100])

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.alert_email]
      subscriber_sns_topic_arns  = [aws_sns_topic.budget_alerts.arn]
    }
  }

  # Budgets checks it may publish to the topic when the subscriber is added,
  # so the topic policy must exist first.
  depends_on = [aws_sns_topic_policy.budget_alerts]
}
