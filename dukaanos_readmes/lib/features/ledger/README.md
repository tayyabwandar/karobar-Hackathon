# Customer Credit Ledger and Reminders (`features/ledger/`)

This feature records customer credit activity (*udhaar*), payments, outstanding balances, due dates, and reminder drafts. Ledger data is financially sensitive and must be protected by business-level authorization.

## Ledger model

Use an append-oriented ledger with traceable entries. A typical convention is:

- Debit entry: increases the amount the customer owes.
- Credit entry: reduces the amount the customer owes.

Under this convention:

`Outstanding balance = total debits - total credits`

The convention must be documented and used consistently across database functions, repositories, reports, and UI labels. A correction to a posted entry should use a reversal or adjustment rather than silently changing historical financial activity.

## Functional responsibilities

- Display customer contact details and approved credit terms.
- Display ledger entries in chronological order.
- Record credit sales through the approved sales workflow.
- Record payments with date, amount, method, and optional reference.
- Allocate payments according to the documented policy.
- Display current balance, due dates, overdue amount, and payment history.
- Support credit limits where enabled.
- Generate an explainable attention indicator using documented factors such as days overdue, overdue amount, credit-limit utilization, and repayment history.
- Generate editable payment reminder drafts using verified customer and balance data.
- Store reminder status and history.

## Financial rules

- Never use an LLM to calculate authoritative balances, payment allocations, or risk/attention scores.
- Calculate balances from posted ledger entries or a reconciled backend-maintained balance.
- Post a payment and its ledger credit atomically.
- Prevent duplicate payment posting with idempotency keys and appropriate database constraints.
- Validate positive amounts, currency precision, and business ownership.
- Do not silently reject a customer, change their credit limit, or make an automated credit decision based on a score.

## Reminder rules

- Generate reminder text as a draft from verified data.
- Let the user review and edit the message.
- Require approval before sending through a real messaging provider.
- Respect customer consent, provider templates, and messaging rules.
- Clearly label reminders marked as simulated or manually sent; do not claim delivery unless the provider confirms it.

## Acceptance criteria

- Credit sales create the expected debit entry.
- Payments create the expected credit entry.
- The displayed balance reconciles with ledger entries.
- Duplicate requests do not duplicate payments.
- Overdue calculations follow the documented timezone and due-date rules.
- Attention indicators show their contributing factors.
- Reminder drafts use actual balances and are not sent without approval.

## Testing

Test debit/credit sign conventions, exact decimal arithmetic, payment allocation, duplicate payment attempts, reversals, partial payments, due-date boundaries, timezone behavior, credit-limit utilization, explainability, and reminder approval/status handling.
