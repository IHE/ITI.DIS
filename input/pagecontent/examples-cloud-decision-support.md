<div markdown="1" class="stu-note">
**Informative example.** The patient context, authorization, signing key, and URLs are synthetic. See [UC-4 Cloud Decision Support](volume-1.html#1pxx424-use-case-4-ai-assisted-clinical-decision-support-cloud-deployment).
</div>

An EHR prepares the authorized data for one encounter before sending them to a cloud decision support service. The [FHIR R4 `Task` for the job](Task-uc4-cloud-decision-support-job.html) selects a versioned HTTPS List for an R4 Patient, Encounter, and linked Observations. The Manager and De-Identifier operate within the hospital trust boundary. The EHR invokes the job synchronously.

## Approved Policy and Delivery

The de-identification job references the [synthetic Data Request Authorization](DocumentReference-uc4-care-approval.html) and selects the permission that binds its set to the approved policy version.

The EHR declares `https://governance.example.org/policies/uc4-cloud-decision-support|1.0` and carries the approved [DPV–ODRL Policy DocumentReference](DocumentReference-uc4-cloud-decision-support-policy.html) and its detached [Signature Provenance](Provenance-uc4-cloud-decision-support-policy-signature.html) directly inside `Task.contained`. The payload-set metadata's `policyContent` references `#approved-policy` (a contained `DISPolicy` `DocumentReference`), and `policySignature` references `#approved-policy-signature` (a contained `DISSignatureProvenance` `Provenance` carrying the issuer's detached JWS in `Provenance.signature[0].data`).

The policy selects the patient's structured `pd:Identifier` and `pd:Name` data. The Manager uses the [FHIR R4 DPV Category Mapping](volume-3-execution-plan.html#fhir-r4-dpv-mapping) to compile salted pseudonymization of `Patient.identifier` within the authorized `cloud-cds-2026` linkage scope and removal of `Patient.name`. The selected Encounter and Observations retain references that resolve to the pseudonymized Patient. A real release needs approved rules covering any additional identifying content in its selected resources.

<a name="signature-verification"></a>

## Verify the Policy Document Signature

This example deployment requires a detached Policy `DocumentReference` signature (`DIS-SignatureProvenance`) in both delivery modes. It uses an independently provisioned synthetic public key for the approval authority. Its local settings accept the authorization through a trusted repository and establish execution-plan integrity through authenticated retrieval of the assigned revision. It releases clinical output and transformation Provenance to the EHR and keeps the supporting authorization and policy documents with the Manager.

```json
{
  "kty": "RSA",
  "n": "yik4zEyz4_DJInzdOWwZe_bPNBJ3wtgybOrNmWyNSwqf-uzPui19llFToQuvJ5nsv8yndEC96DHYqqWwohzcr2YdZ7fMyIiPiEpAaONJE14QGDByXG61rdrr27W-s5uZTa34Il-B_z6eUy3M7Uqxx3iMRERKrq-KbiN_ynpPYmSWt9obdfxTl_C6vSzX4iKrjueZH2GyWiW1TzlUP4bu1EUbZ27qnK_QrCKAD8SdzORDgDOBywce00VYQgTgjl8jvv2t-meOfgivvdgp_bYrX3Wac3KpaU0uErL8mQ46HAZhKT9e9rjDt5xKJ8es25Ya7-yvDx9BhQN8h5KeXyvbPw",
  "e": "AQAB",
  "kid": "dis-example-issuer-rs256"
}
```

1. Resolve the contained `DocumentReference` referenced by `policyContent` (`#approved-policy`) and confirm its `extension[dis-canonical-version]` matches the canonical URL and business version approved by the selected permission. The same `DocumentReference` (and its detached [Signature Provenance](Provenance-uc4-cloud-decision-support-policy-signature.html)) can be obtained from the trusted policy repository.
2. Resolve the contained `Provenance` referenced by `policySignature` (`#approved-policy-signature`), verify that `Provenance.target[0].reference` points to `#approved-policy` (or to the exact versioned `/DocumentReference/{id}/_history/{vid}` URL when repository-resolved), read `Provenance.signature[0]` (`targetFormat = application/fhir+json`, `sigFormat = application/jose`), and Base64-decode its `data` to obtain the detached compact JWS. Confirm that the protected header identifies `RS256` and the provisioned `kid`, and confirm that `Provenance.signature[0].who` identifies the trusted approval authority.
3. For this example's signing procedure, serialize the complete target Policy `DocumentReference` resource as canonical UTF-8 JSON with alphabetically sorted object properties, original array order, and no whitespace between tokens (preserving whitespace inside string values). Because the signature lives in a detached `Provenance` resource rather than inside the signed document, no fields need to be stripped from the target `DocumentReference` prior to serialization.
4. Verify the detached JWS over those UTF-8 bytes using the provisioned key, per [RFC 7515 Appendix F](https://www.rfc-editor.org/rfc/rfc7515#appendix-F). The original policy verifies. Changing its `masterIdentifier`, `dis-canonical-version`, or embedded ODRL attachment makes verification fail. (When carried inline in `Task.contained`, `meta.versionId` is omitted per FHIR R4 `dom-4`; repository-hosted copies include `meta.versionId` and sign over those exact bytes.) The Manager also checks the grant and policy currency (`context.period`) before admission.

## Synchronous Exchange

| Step | Exchange | What to verify |
|---|---|---|
| 1 | The EHR submits the job through ITI-x1 and waits on the original HTTP call. | The Manager validates authorization, the signed policy, and the exact versions selected by the List. |
| 2 | The Manager dispatches one de-identification task through ITI-x3 with the versioned input selection, compiled plan and reversible mode. | The worker applies the approved rules, preserves the clinical references, and returns `200 OK` with the result package, Provenance, and the protected `generatedLookupTable` parameter. |
| 3 | The Manager validates the result and evidence and retains the lookup table in the hospital. It returns `200 OK` on ITI-x1 with the pseudonymized result and Provenance. | The returned `payloadResult` reuses `encounter-context-r4`. The EHR-facing response contains the approved result and evidence. The mapping stays with the Manager. |
{: .grid}

The EHR sends the pseudonymized clinical data to the cloud service outside DIS. On return, the recommendation identifies the encounter's patient by the project pseudonym. The EHR uses authorized resolution within the hospital to associate the recommendation with the patient chart.
