# Suppliers, Bills, and Purchase-Price Monitoring (`features/suppliers/`)

This feature manages supplier records and reviewed supplier bills. It identifies potential purchase-price changes by comparing verified, normalized historical purchase prices.

## Primary workflow

```text
Select or capture supplier bill
    ↓
Validate file and upload to private storage
    ↓
Backend extracts structured invoice data
    ↓
Match supplier, products, packages, and units
    ↓
Normalize comparable unit prices
    ↓
Compare against verified purchase history
    ↓
Show price changes and confidence/uncertainty
    ↓
User reviews and corrects extraction
    ↓
Approve bill
    ↓
Record bill, price history, and approved stock movements
```

## Functional responsibilities

- Maintain supplier profiles and supplier-product relationships where useful.
- Accept supported invoice images and PDFs within configured size and type limits.
- Store uploaded documents privately and apply access controls.
- Request extraction through a trusted server-side Gemini integration.
- Extract supplier identity, invoice number/date, line descriptions, quantities, units, package sizes, unit prices, discounts, taxes, and totals when available.
- Match extracted supplier items to catalogue products, while exposing uncertain matches.
- Compare prices only after normalizing compatible quantities and units.
- Display previous and current verified prices, percentage change, dates, supplier, and source document.
- Use a configurable alert threshold; the proposed initial default is 5%, subject to product approval.
- Support review, editing, approval, rejection, and duplicate-invoice checks.

## Comparison rules

- Do not compare different package sizes without converting to a common unit.
- Do not compare incompatible units or product variants as if they were identical.
- Clearly identify the basis of comparison, such as price per litre, kilogram, or individual unit.
- Account for taxes, discounts, and freight only when their treatment is defined and source data supports it.
- Do not infer a price increase from a low-confidence product match.
- A price alert is informational; it must not automatically change the retail selling price.

## Acceptance criteria

- Supported bills can be uploaded and reviewed.
- Extraction uncertainty and product-match uncertainty are visible.
- Unit normalization is correct for supported cases.
- Historical comparisons use verified records only.
- Duplicate bills are detected or safely rejected.
- Approval saves the bill, price history, and approved stock effects exactly once.
- Rejected or unapproved extractions do not change stock or verified price history.

## Testing

Test image/PDF validation, unreadable and incomplete documents, package-size normalization, unit conversion, discounts and taxes, threshold boundaries, product mismatches, duplicate invoice handling, approval atomicity, and private file access policies.
