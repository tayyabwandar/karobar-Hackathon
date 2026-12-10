# Shelf-Photo Stock and Expiry Audit (`features/shelf_audit/`)

This feature uses a shopkeeper-provided shelf or storage-area photograph to identify possible product observations, visible facings, and readable expiry information. It creates a reviewable audit; it does not claim that one image reveals the shop's total stock.

## Primary workflow

```text
Capture or choose photograph
    ↓
Validate file and upload privately
    ↓
Backend runs visual extraction
    ↓
Return candidate products, counts, dates, and uncertainty
    ↓
Match candidates against catalogue and inventory lots
    ↓
Shopkeeper reviews and edits observations
    ↓
Approve audit
    ↓
Save audit record and only explicitly approved adjustments
```

## Functional responsibilities

- Capture an image with the device camera or select one from the gallery.
- Validate file format, size, and access permissions.
- Upload to private storage.
- Request multimodal analysis through a trusted backend function.
- Present likely product identity, brand/variant candidates, visible facing count, readable expiry date, and possible packaging issues.
- Show confidence and uncertainty for each observation.
- Allow the user to correct product matches, counts, and dates.
- Compare visible facings with recorded stock without implying they are equal to total inventory.
- Support inventory lots with quantity, batch/lot reference, and expiry date where available.
- Display configurable expiry groups, such as expiring within 7 days, within 30 days, and already expired.
- Offer FEFO (First Expiring, First Out) guidance when lot data supports it.
- Save an audit record and any stock adjustment only after explicit approval.

## Important limitations

- Products in storage, back rooms, delivery areas, or outside the camera frame are not visible in the photograph.
- Occlusion, glare, low resolution, similar packaging, and unreadable labels can reduce model accuracy.
- Never invent an expiry date or batch identifier that cannot be read.
- A model confidence value is an estimate, not a guarantee of correctness.
- Do not alter recorded inventory from unapproved image analysis.
- Keep the original image reference and review outcome according to the approved retention policy.

## Acceptance criteria

- A supported photo can be submitted for analysis.
- Results distinguish detected observations from recorded inventory.
- Uncertain product and expiry matches are clearly flagged.
- The user can correct observations before approval.
- An unapproved analysis creates no stock adjustment.
- Approved audit and adjustment records are traceable.
- Expiry alerts and FEFO guidance use verified lot data and correct date boundaries.

## Testing

Test file validation, upload failures, empty/poor-quality images, low-confidence detections, duplicate products, unreadable expiry labels, date boundaries and timezone rules, business-scoped file access, audit approval, and prevention of unapproved inventory changes.
