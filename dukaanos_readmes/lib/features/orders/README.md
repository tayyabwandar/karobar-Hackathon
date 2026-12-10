# Orders, Messaging Intake, and Invoices (`features/orders/`)

This feature converts a customer request into a reviewed order and, after explicit approval, a posted sale and invoice. It supports pasted DM/WhatsApp text in demo mode and may connect to an approved real messaging integration through the backend.

## Primary workflow

```text
Customer message
    ↓
Submit or receive message
    ↓
Server-side AI extraction
    ↓
Validate structured draft
    ↓
Match customer and catalogue products
    ↓
Show ambiguities and missing information
    ↓
Shopkeeper reviews and edits
    ↓
Shopkeeper approves
    ↓
Post sale atomically
    ├── Create invoice and sale items
    ├── Record stock movements
    └── Record customer ledger debit, if credit is used
```

## Functional responsibilities

- Accept pasted English, Urdu, or Roman Urdu message text to the extent supported by the selected model.
- Display whether an incoming message is a demo sample or from a real configured provider.
- Submit extraction requests to the trusted backend; do not call Gemini with a bundled secret from Flutter.
- Present extracted customer details, product candidates, quantities, units, and special instructions.
- Flag uncertain matches and missing fields for correction.
- Resolve products against the business catalogue and prices from trusted records.
- Let the shopkeeper edit the draft before approval.
- Preview invoice line items, subtotal, discounts, taxes, and total according to documented shop settings.
- Generate a printable/shareable invoice after the sale has been posted.
- Show order, sale, and invoice status distinctly.

## Financial and inventory invariants

- An AI draft must not create a sale or alter stock.
- Recalculate authoritative totals on the backend using trusted catalogue prices and exact decimal arithmetic.
- Check product availability according to the approved stock policy before posting.
- Post the sale, sale items, stock movements, and applicable ledger debit in one atomic operation.
- Use idempotency protection so retries cannot post the same order twice.
- Preserve the source message and review history only according to the approved privacy and retention policy.
- Do not silently substitute a product when the match is ambiguous.

## Messaging integration boundary

The mobile client communicates with a backend messaging adapter. Real WhatsApp webhook verification, token use, message sending, and status processing belong on the server. Outbound messages require the necessary user approval and must obey provider policy and customer consent. A demo action must be labelled as simulated and must never be shown as a real delivery confirmation.

## Acceptance criteria

- A sample message can produce a validated draft.
- Ambiguous items are visibly flagged.
- The user can correct the draft before posting.
- Invoice totals are recalculated and verified by the backend.
- Approval creates exactly one sale and its related stock and ledger records.
- Repeating the same approval request does not duplicate financial or inventory effects.
- The invoice reflects the posted sale, not unapproved AI output.

## Testing

Test extraction parsing, malformed model output, product matching, unit handling, price changes between draft and approval, insufficient stock, exact money rounding, atomic posting, duplicate requests, reversal behavior, and demo-versus-real messaging labels.
