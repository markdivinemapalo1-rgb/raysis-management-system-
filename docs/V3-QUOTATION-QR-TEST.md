# V3 Quotation QR Test

## Scope
This checklist applies only to the `raysis-v3-retail-electronics` development branch. Do not merge or deploy these changes to the live V2 system until the checks below pass and approval is given.

## QR destination
`https://markdivinemapalo1-rgb.github.io/raysis-digital-profile/`

## Code-level checks completed
- The quotation template references the local asset `assets/raysis-profile-qr.svg`.
- The previous external QR image-service URL has been removed from the quotation template.
- The same `quoteMarkup(lastQuote)` output is used for quotation preview and print rendering.
- The QR payload was independently generated and decoded with a QR decoder; it returned the exact destination URL above.

## Manual application test still required
- [ ] Open the V3 development preview (not the live V2 URL).
- [ ] Sign in using a test account and select the Mansa branch.
- [ ] Create a test quotation with clearly marked test customer and item details.
- [ ] Confirm the QR image appears in the quotation preview.
- [ ] Print or save the quotation as PDF.
- [ ] Scan the QR from the printed page or PDF using a phone camera.
- [ ] Confirm it opens the official Raysis Digital Profile.
- [ ] Repeat with Chinsali and confirm the branch address and phone number are correct.
- [ ] Confirm no test quotation has been entered into live V2 or production records.

## Release gate
Do not merge, deploy, or apply database changes as part of this test. Record any failure and fix it on the V3 development branch first.
