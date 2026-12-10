# Dashboard (`features/dashboard/`)

The dashboard gives the shop owner or authorized staff a useful overview of current shop operations. All metrics must be derived from actual business records or clearly labelled development seed data.

## Dashboard content

Potential cards and sections include:

- Today's sales and recent sales activity.
- Outstanding customer credit and overdue amounts.
- Low-stock products.
- Products approaching or past expiry.
- Supplier price-change alerts.
- Orders or extracted documents awaiting review.
- Recent invoices and customer payments.
- Shortcuts to create an order, record a payment, upload a bill, or run a shelf audit.

Only show metrics permitted for the current user's role.

## Data rules

- Scope every query to the authenticated user's authorized business context.
- Use backend-calculated aggregates for financially important totals.
- Define date boundaries using the business's configured timezone.
- Define whether a dashboard metric is based on posted transactions, drafts, or both.
- Avoid presenting cached values as current after a failed refresh.
- Make empty states informative when a new shop has no transactions.
- Clearly distinguish seeded demonstration data from real business data.

## UX expectations

- Prioritize the most actionable information on a phone screen.
- Provide pull-to-refresh or an equivalent refresh action where appropriate.
- Show loading placeholders and recoverable error states.
- Allow cards to navigate to the relevant filtered feature screen.
- Do not use decorative charts that imply data the system does not have.

## Acceptance criteria

- Dashboard totals reconcile with the underlying posted records and documented definitions.
- Business switching updates the dashboard data.
- Role restrictions are respected.
- Empty, loading, and failure states are usable.
- Tapping an actionable card opens the correct feature and context.

## Testing

Test metric formatting, timezone boundaries, empty-state behavior, business-context changes, role visibility, refresh failures, and reconciliation of displayed figures against known test records.
