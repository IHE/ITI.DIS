This volume contains the DIS Profile transaction specifications. Each section defines the scope, actor roles, interaction model, and expected actor behaviors for one transaction. The transaction tables define the R4 message contract.

The following transactions are specified in this volume:

- [Submit De-Identification Job \[ITI-x1\]](#23x1-submit-de-identification-job-iti-x1)
- [Submit De-Identification Task \[ITI-x3\]](#23x3-submit-de-identification-task-iti-x3)
- [Retrieve Job Output \[ITI-x4\]](#23x4-retrieve-job-output-iti-x4)
- [Retrieve Task Output \[ITI-x7\]](#23x7-retrieve-task-output-iti-x7)

<a name="grouped-payload-parameters"> </a>

## Shared Work Orders and Payload Sets

ITI-x1 and ITI-x3 each define one required operation input named `workItem` of type `Task`. The sender SHALL POST the applicable profiled R4 Task directly as the request body. The body carries one complete work order. Successful HTTP 200 responses use R4 `Parameters`. Polling GET requests have no body. The [asynchronous cancellation contract](#asynchronous-cancellation) defines DELETE messages at the same polling URLs.

| Transaction | Input | Successful response |
|-------------|-------|---------------------|
| ITI-x1 Submit De-Identification Job | FHIR R4 `Task` conforming to the [De-Identification Job profile](StructureDefinition-DIS-DeIdentificationJob.html) with one authorization and one or more payload sets. | HTTP 200 with one `payloadResult` per submitted set and one `validationStatus`, or HTTP 202 with `Content-Location` and an empty body for an accepted async job. |
| ITI-x3 Submit De-Identification Task | FHIR R4 `Task` conforming to the [De-Identification Task profile](StructureDefinition-DIS-DeIdentificationTask.html) with one assigned set and its execution instructions. | HTTP 200 with one `payloadResult` and one `validationStatus`, plus a protected `generatedLookupTable` when required, or HTTP 202 with `Content-Location` and an empty body for an accepted async task. |
| ITI-x4 Retrieve Job Output | Authorized GET or DELETE of an asynchronous job polling URL. | HTTP 200 with the same body as synchronous ITI-x1 success. HTTP 202 indicates processing is pending and carries no result. |
| ITI-x7 Retrieve Task Output | Authorized GET or DELETE of an asynchronous task polling URL. | HTTP 200 with the same body as synchronous ITI-x3 success. HTTP 202 indicates processing is pending and carries no result. |
{: .grid}

The sender SHALL assign a business identifier with a system and value to the work order. The receiver SHALL correlate work and handle retries according to the [shared identifier and retry rules](#submission-retries). For asynchronous acceptance, it SHALL associate the polling URL with the accepted work order and its identifier. Access to the polling URL requires the authorization defined for ITI-x4 or ITI-x7.

The receiver SHALL reject a malformed submission or a request body that fails to conform to the required Task profile with HTTP 400 and an R4 `OperationOutcome`. Successful results carry evidence inside the result package. `validationStatus` is `valid` on successful completion. Failure responses carry an `OperationOutcome` and withhold the result. A POST without `Prefer: respond-async` selects synchronous processing. A synchronous success returns the result on the original call. The receiver MAY retain a completed Task independently of the response. A receiver SHALL reject an async request with HTTP 422 and an R4 `OperationOutcome` if the applicable option is unsupported. It SHALL NOT accept that submission for synchronous processing. The bulk-file cohort binding requires async job selection. Execution mode is selected independently.

Each request set uses a coded Task input with a manifest attachment and [DIS Payload Set Metadata](StructureDefinition-dis-payload-set.html). Each result set uses a named `payloadResult` parameter with the following parts. The `payloadResult` SHALL omit outer `manifest` and `evidence` parts. See [Volume 3](volume-3-payload-bindings.html#payload-set-delivery) for manifest formats and target resolution.

| Part | Cardinality | Encoding | Meaning |
|------|-------------|----------|---------|
| `setId` | 1..1 | `valueString` | Nonempty job-local identifier, reused from the request set |
| `payloadBinding` | 1..1 | `valueCode` | Binding that governs the set |
| `payloadVersion` | 1..1 | `valueCode` | Version defined by that binding |
| `manifestFormat` | 1..1 | `valueCode` | Use `dis-resource-list` or `fhir-bulk-data` |
| `resultPackage` | 1..1 | `valueAttachment` | [R4 DIS Result Package](volume-3-fhir-delivery.html#result-evidence-placement) with a FHIR media type and exactly one of inline `data` or an authorized HTTPS `url` |
{: .grid}

The Manager SHALL preserve set identity, binding, and version when changing how manifest entries are made available. Where a task processes a subset, its delivery description SHALL identify that subset. Before releasing job results, the Manager SHALL validate all output sets and any cross-set relationships required by the authorization and approved policies. A job that requires cross-set linkage SHALL be rejected if the selected bindings and policies cannot provide and validate that linkage.

See the [UC-2 job with R4 and R5 payload sets](examples-grouped-fhir-job.html) for complete submission, dispatch, and result examples and the [UC-3 pathology order](examples-reversible-pathology.html) and [UC-4 cloud decision support](examples-cloud-decision-support.html) examples for synchronous jobs and tasks.

<a name="transaction-authorization"> </a>

## Shared Transaction Authorization and Audit

The initiating actor SHALL present an IUA access token under [ITI-72](https://profiles.ihe.net/ITI/IUA/) on each external DIS submission, recovery request, poll and cancellation request. The responder SHALL apply ITI-72 before the DIS work item check and before disclosing or changing work item state. A FHIR server supporting DIS transactions SHALL declare IUA in `CapabilityStatement.rest.security.service` on the applicable server REST entry using code `IUA` from `http://profiles.ihe.net/fhir/ihe.securityTypes/CodeSystem/securityTypes`.

- **HTTP 401.** Return this response if the token is missing or fails the ITI-72 checks, including token verification, applicable scope or audience checks, or enforcement of IUA access policy.
- **HTTP 403.** After ITI-72 succeeds, return this response if the additional DIS authorization check denies the action. This includes denial under the submitted data request authorization or the rules for job or task access, recovery, cancellation or release.

In either case, the responder SHALL return an R4 `OperationOutcome` and SHALL leave work item state unchanged. The data request authorization governs the approved data scope and policy. Access credentials identify and authorize the actor for the transaction or for the specific service hosting referenced data. Apply the [referenced input and result access rules](volume-3-payload-bindings.html#3pxx32-authorization-and-stable-retrieval) when data travels by reference.

Before polling or cancelling, the initiator SHALL verify that the polling URL identifies an HTTPS endpoint authorized to serve that work item on behalf of the original responder. If a redirect is used, the initiator SHALL verify the destination before sending credentials or issuing the request there. It SHALL use credentials valid for the destination. An authorization denial SHALL omit work item state, results, evidence, and protected transformation material.

Audit records SHALL distinguish a new submission, a recovery request, a poll, a cancellation request, and the applicable outcome. Use opaque work item and audit correlation identifiers when known. Audit records and error diagnostics SHALL exclude raw access tokens, signed access URLs, source payload bodies, salts, and supplied or generated lookup contents.

<a name="asynchronous-polling-lifecycle"> </a>

## Shared Asynchronous Polling Lifecycle

<a name="asynchronous-capability-declaration"></a>

### Capability declaration

An actor declaring DIS-ASYNC-JOB or DIS-ASYNC-TASK SHALL include one [DIS Asynchronous Processing Support extension](StructureDefinition-dis-async-support.html) with `valueBoolean = true` on the corresponding `CapabilityStatement.rest.operation` entry of its implementation CapabilityStatement. The extension declares support for polling and cancellation in ITI-x4 or ITI-x7. The operation definition and REST mode identify the exchange and role.

| Option | Operation entry | Client | Server |
|---|---|---|---|
| DIS-ASYNC-JOB | `submit-dis-job` | De-Identification Requester | De-ID Manager or externally invoked Integrated actor |
| DIS-ASYNC-TASK | `submit-dis-task` | De-ID Manager | De-Identifier |
{: .grid}

An implementation SHALL omit the extension on entries for which it does not support asynchronous processing. Before selecting asynchronous processing with `Prefer: respond-async`, the initiator SHALL verify the peer's declaration on the corresponding server entry. For example, a De-Identifier supporting asynchronous task processing includes the following operation entry under `rest.mode = server`.

```json
{
  "name": "submit-dis-task",
  "definition": "https://profiles.ihe.net/ITI/DIS/OperationDefinition/submit-dis-task",
  "documentation": "Terminal polling outcomes and submission replay records are each retained for at least 24 hours. The maximum pending cancellation interval is 10 minutes. Cancellation outcomes are retained for at least 24 hours.",
  "extension": [
    {
      "url": "https://profiles.ihe.net/ITI/DIS/StructureDefinition/dis-async-support",
      "valueBoolean": true
    }
  ]
}
```

### Polling and retention

For ITI-x4 and ITI-x7, the responder SHALL keep the polling URL usable while processing is pending. It SHALL document a minimum terminal retention period in the applicable submission server operation's CapabilityStatement documentation. The period starts when a terminal outcome is recorded. During that period the responder SHALL keep the polling URL and terminal outcome available, subject to current retrieval authorization and the result release rules. For accepted cancellation, also apply the [cancellation retention rules](#asynchronous-cancellation). An expired polling URL is a retrieval error.

<a name="submission-retries"> </a>

## Shared Work Order Identifier and Retry Rules

These rules apply to ITI-x1 and ITI-x3. The receiver SHALL identify a submission by the receiving deployment and operation, the authenticated submitting actor, and the exact `Task.identifier.system` and `Task.identifier.value` pair. Credential changes that still authenticate the same actor preserve that scope. The submitter SHALL assign a fresh pair for each distinct work order in that scope. The business identifier is independent of the FHIR logical ID and polling URL.

A retry is equivalent when it preserves the scope, the exact FHIR JSON body bytes after HTTP content decoding, and the original selection for `Prefer: respond-async`. The sender SHALL preserve the original body bytes for retries. The receiver MAY retain a protected fingerprint of those bytes for comparison.

The receiver SHALL enforce a single admission per scoped identifier, including for concurrent requests. It SHALL record the binding before starting work and make an asynchronous acceptance and its original polling URL recoverable before sending HTTP 202. An ordinary equivalent repeat uses the recorded submission. An authorized repeat with changed bytes or processing selections SHALL return HTTP 409 with an R4 `OperationOutcome` indicating an identifier conflict.

To recover an uncertain submission outcome, the sender SHALL POST the equivalent request to the original operation with `DIS-Submission: recover`. The receiver SHALL check only the existing record and SHALL NOT create or restart work. The receiver SHALL authorize recovery under the original submitting actor's authenticated identity and current permissions. Renewed credentials may identify the same actor. Successful replayed results are subject to the original result release rules.

| Recorded state | Response to an authorized equivalent repeat |
|---|---|
| Initial admission or synchronous execution is pending | HTTP 409 with `DIS-Submission: pending` and an R4 `OperationOutcome`. The receiver SHOULD include `Retry-After` in seconds. |
| Asynchronous work was accepted and its polling URL remains available | The original HTTP 202 acceptance with the same `Content-Location`. Include `DIS-Submission: replayed`. The sender polls that URL for current status. |
| A definitive rejection or synchronous outcome is retained | The recorded response with `DIS-Submission: replayed`. For a synchronous ITI-x3 assignment include the [recorded task outcome](#synchronous-task-recovery). |
| The receiver knows the recorded response or polling URL has expired | HTTP 410 with an R4 `OperationOutcome`. |
| No record is visible to the authorized sender and recovery only was requested | HTTP 404 with an R4 `OperationOutcome`. This response does not establish that the original submission was rejected or that work has stopped. |

{: .grid}

The receiver SHALL document its minimum replay retention period in the applicable server operation's CapabilityStatement documentation. It SHALL retain the binding while work is active, for at least the documented period after a terminal outcome or definitive rejection, and for at least as long as the polling URL is valid. After an uncertain submission, the sender SHALL use recovery-only mode. A missing record or expired URL alone SHALL NOT cause the sender to submit replacement work. After a recorded definitive rejection, a fresh submission uses a new identifier. Recovery responses SHALL include `Cache-Control: no-store`.

<a name="synchronous-task-recovery"> </a>

### Synchronous Task Recovery

For a synchronous ITI-x3 submission, the De-Identifier SHALL record the outcome classification with the terminal response in the scoped replay record before sending that response. It SHALL retain the classification for the same period as the response. On an authorized replay of the retained terminal response to an equivalent submission, the De-Identifier SHALL return the recorded status and body with `DIS-Submission: replayed` and exactly one `DIS-Task-Outcome` header as follows.

| `DIS-Task-Outcome` value | Meaning |
|---|---|
| `rejected` | The De-Identifier definitively rejected the assignment before starting execution. The replay carries the recorded rejection status and an R4 `OperationOutcome`. |
| `completed` | Execution finished successfully and the De-Identifier recorded an HTTP 200 result. |
| `failed` | Execution started and stopped with a recorded processing failure. The replay carries the recorded error status and an R4 `OperationOutcome`. |
{: .grid}

The De-Identifier SHALL omit `DIS-Task-Outcome` on pending, expired or absent records and when the current recovery or result disclosure authorization checks fail. It SHALL also omit this header on identifier conflicts and asynchronous acceptance replays. The original replay authorization and result release rules apply to the status, headers and body.

For an uncertain synchronous assignment, the Manager SHALL use recovery-only requests for the exact original submission. An authorized replay of that submission with a classification consistent with the replayed response establishes a known outcome. `rejected` establishes that execution did not start. `completed` and `failed` establish that execution has stopped. A pending replay check, HTTP 404 or 410, a denial of the recovery request itself, a transport error or an invalid replay leaves the assignment unresolved. A replay with a missing, unknown, repeated or inconsistent `DIS-Task-Outcome` value is invalid for this purpose. In particular, an `OperationOutcome` or an HTTP status alone does not establish a terminal outcome on a recovery request.

<a name="asynchronous-cancellation"> </a>

## Shared Asynchronous Cancellation Contract

This contract applies to asynchronous jobs under [DIS-ASYNC-JOB](volume-1.html#1pxx24-asynchronous-job-processing-option) and asynchronous tasks under [DIS-ASYNC-TASK](volume-1.html#1pxx25-asynchronous-task-processing-option). It uses the `DELETE` interaction on the polling URL, following the [FHIR R4 Asynchronous Request Pattern]({{site.data.fhir.path}}async.html). The polling URL identifies the accepted work item.

### Capability and submission

Every asynchronous job or task accepted through ITI-x1 or ITI-x3 supports cancellation on its polling URL. The [asynchronous processing support extension](#asynchronous-capability-declaration) covers both polling and cancellation. The initiator selects asynchronous processing with `Prefer: respond-async`. A receiver SHALL reject `DIS-Cancellation: required` on either submission operation with HTTP 400 and an R4 `OperationOutcome`. The HTTP 202 acceptance identifies the polling URL in `Content-Location`. See the [submission recovery rules](#submission-retries) if the acceptance response is lost.

### Cancellation and polling responses

The initiator SHALL send an authorized `DELETE` with an empty body to the exact `Content-Location` returned at submission. The receiver SHALL enforce cancellation authorization independently of polling authorization. It SHALL apply the [shared authorization denial rules](#transaction-authorization) and withhold cancellation details on a denial. The following responses apply to authorized cancellation requests and authorized polls of the same URL. Responses for pending, cancelled, or unconfirmed cancellation SHALL contain `Cache-Control: no-store` and SHALL withhold all results for the work item. The receiver SHALL document its maximum pending confirmation interval and minimum terminal cancellation status retention period in the corresponding server operation's CapabilityStatement documentation. The confirmation interval starts when cancellation is accepted. The retention period starts when the receiver first records `cancelled` or `unconfirmed`. The receiver SHALL keep the polling URL available through both intervals.

| State or outcome | Response to cancellation request | Response to subsequent poll |
|---|---|---|
| Cancellation accepted and still pending | HTTP 202 with `DIS-Cancellation: pending` and an empty body. | HTTP 202 with `DIS-Cancellation: pending` and an empty body. |
| Cancellation confirmed | HTTP 204 with `DIS-Cancellation: cancelled` and an empty body. | HTTP 410 with `DIS-Cancellation: cancelled` and an R4 `OperationOutcome`. |
| Cancellation accepted, confirmation interval expired with work still unconfirmed | HTTP 422 with `DIS-Cancellation: unconfirmed` and an R4 `OperationOutcome`. | The same HTTP 422 outcome. |
| Job cancellation rejected while an original synchronous submission is still in flight | HTTP 409 with an R4 `OperationOutcome` describing the conflict without exposing worker details. | Ordinary job polling continues. |
| Work was already terminal before cancellation took effect | HTTP 409 with an R4 `OperationOutcome` describing the conflict. | The ordinary terminal response for that work item. |

{: .grid}

For pending cancellation, the receiver SHOULD include `Retry-After` in seconds. A repeated authorized `DELETE` while cancellation is pending or its outcome is retained SHALL report the recorded state without restarting work or cancellation. If the receiver establishes that cancellation is confirmed after recording `unconfirmed` and while the polling URL remains available, it SHALL record `cancelled` and return the confirmed cancellation responses on subsequent requests. The minimum cancellation retention period starts again when the receiver records this confirmation. Once the polling URL expires, the ordinary expired URL response applies. An HTTP 410 or 422 without the specified `DIS-Cancellation` value SHALL NOT be treated as a cancellation outcome. An endpoint outage, missing response, authorization denial, or expired polling URL SHALL NOT be treated as proof that the work stopped.

The receiver SHALL resolve the race between accepting cancellation and making the terminal processing outcome available. If cancellation takes effect first, it SHALL prevent release of results for the work item and apply the existing cleanup requirements. If the terminal processing outcome takes effect first, cancellation leaves that outcome in place. Each actor SHALL audit cancellation requests and outcomes using the applicable DIS audit requirements.

<a name="23x1-submit-de-identification-job-iti-x1"> </a>

## 2:3.x1 Submit De-Identification Job [ITI-x1]

### 2:3.x1.1 Scope

The Submit De-Identification Job transaction is used by the De-Identification Requester to submit a de-identification job to the De-ID Manager (or Integrated De-ID Manager/De-Identifier). The submission declares the approved de-identification policy by canonical URL and version, presents evidence of the approved data request, and includes references to the processing targets. The Requester may optionally carry the Policy `DocumentReference` (and optional detached `Provenance` signature) directly in `Task.contained`. The de-identification policy is a reusable knowledge artifact that may be approved for multiple independent data requests. The De-ID Manager validates the submission, verifies that the presented policy matches the policy approved in the data request authorization, compiles the policy into a payload-specific execution plan, orchestrates task execution via ITI-x3 (or executes internally for the Integrated actor), and returns de-identified output and provenance evidence. The transaction supports both synchronous and asynchronous response modes.

See the informative example of [submitting a job with an inline R5 resource and hosted DICOM inputs](draft-native-payload-bindings.html#job-submission).

### 2:3.x1.2 Actors Roles

Table 2:3.x1.2-1 lists the actors and their roles in this transaction.

<p id="t3.x1.2-1" class="tableTitle"><strong>Table 2:3.x1.2-1: ITI-x1 Actor Roles</strong></p>

| Actor | Role |
|-------|------|
| [De-Identification Requester](volume-1.html#de-identification-requester) | Initiates the job submission, declaring the approved policy and presenting evidence of the approved data request, and receives de-identified output and evidence |
| [De-ID Manager](volume-1.html#de-id-manager) | Receives the job request, validates the authorization and policy, orchestrates execution, and returns de-identified output and evidence |
| [Integrated De-ID Manager/De-Identifier](volume-1.html#integrated-de-id-manager-de-identifier) | Acts as Responder in place of the De-ID Manager when ITI-x1 is supported (Optional for this actor) |
{: .grid}

### 2:3.x1.3 Referenced Standards

- [W3C ODRL 2.2](https://www.w3.org/TR/odrl-model/) — DIS authorization and transformation content
- [HL7 FHIR R4]({{site.data.fhir.path}}) — HL7 FHIR Release 4.0.1
- [HL7 FHIR R4 RESTful API]({{site.data.fhir.path}}http.html) — FHIR RESTful interactions
- [HL7 FHIR R4 Operations]({{site.data.fhir.path}}operations.html) — FHIR operation framework
- [HL7 FHIR R4 Asynchronous Request Pattern]({{site.data.fhir.path}}async.html) — async processing pattern (when DIS-ASYNC-JOB is supported)
- [HL7 FHIR R4 Task]({{site.data.fhir.path}}task.html) — work-order request
- [HL7 FHIR R4 DocumentReference]({{site.data.fhir.path}}documentreference.html) — data request authorization and policy carrier
- [HL7 FHIR R4 Parameters]({{site.data.fhir.path}}parameters.html) — successful operation result envelope
- [HL7 FHIR R4 OperationOutcome]({{site.data.fhir.path}}operationoutcome.html) — error reporting
- [HL7 FHIR R4 Provenance]({{site.data.fhir.path}}provenance.html) — cryptographic signature attestation and de-identification evidence
- [RFC 7515](https://datatracker.ietf.org/doc/html/rfc7515) / [RFC 7517](https://datatracker.ietf.org/doc/html/rfc7517) — JSON Web Signature (JWS) and JSON Web Key (JWK), for detached signature verification (including inline `policyContent` / `policySignature`)

### 2:3.x1.4 Interactions and Messages

Figure 2:3.x1.4-1 shows the interaction for the Submit De-Identification Job transaction. The synchronous flow is shown. In asynchronous mode (DIS-ASYNC-JOB), the Manager returns a 202 Accepted response with a job handle; the Requester retrieves output and evidence using ITI-x4.

<p><a href="dis-iti-x1-interactions.png"><img src="dis-iti-x1-interactions.png" alt="ITI-x1 submit de-identification job interaction diagram" width="636" style="max-width: 100%; height: auto;" /></a></p>

**Figure 2:3.x1.4-1: ITI-x1 Interaction Diagram**

#### 2:3.x1.4.1 Submit De-Identification Job Request Message

##### 2:3.x1.4.1.1 Trigger Events

The De-Identification Requester sends a Submit De-Identification Job Request when it requires de-identification of one or more processing targets under an approved data request. Before initiating this transaction, the Requester SHALL obtain the approved data request authorization. DIS assumes the Requester can read the [exact approved policy](volume-3-policy.html#approved-policy-access) for each payload set.

##### 2:3.x1.4.1.2 Message Semantics

The De-Identification Requester SHALL invoke the `$submit-dis-job` operation using `POST [base]/$submit-dis-job`. The request SHALL use `Content-Type: application/fhir+json`.

The request body SHALL be a FHIR R4 `Task` conforming to the [De-Identification Job profile](StructureDefinition-DIS-DeIdentificationJob.html) with `intent = order` and `status = requested`. The following coded inputs carry the authorization and selected data.

<p id="t3.x1.4.1.2-1" class="tableTitle"><strong>Table 2:3.x1.4.1.2-1: ITI-x1 Job Submission Inputs</strong></p>

| Input code | Cardinality | Value | Description |
|------------|-------------|-------|-------------|
| `authorization` | 1..1 | `valueReference` | Absolute HTTPS version-specific reference (`/DocumentReference/{id}/_history/{vid}`) to the [DIS Data Request Authorization](volume-3-authorization.html#data-request-authorization); MAY include `valueReference.identifier` (`urn:ietf:rfc:3986`) carrying the Agreement `uid` or opaque upstream dataspace `agreementId` for correlation |
| `payload-set` | 1..* | `valueAttachment` with [DIS Payload Set Metadata](StructureDefinition-dis-payload-set.html) on the input | One manifest with the set's binding, version, permission IRI, requested purpose IRI, approved policy and any permitted supplied lookup reference |
{: .grid}

Each set SHALL have a unique `setId`, a `permission` IRI equal to the applicable Agreement permission's `uid`, a `purpose` IRI, and the approved policy as a versioned canonical (`canonical|version`, matching `DocumentReference.masterIdentifier.value` and the [`dis-canonical-version`](StructureDefinition-dis-canonical-version.html) extension). The optional `policyContent` extension references a contained [DIS Policy](StructureDefinition-DIS-Policy.html) `DocumentReference`, and the optional `policySignature` extension references a contained [DIS Signature Provenance](StructureDefinition-DIS-SignatureProvenance.html) `Provenance` attesting that contained policy. The Manager derives the job's reversibility mode from the common mode declared by the approved policies and obtains each set's linkage scope from its policy.

To request asynchronous job processing when both actors support DIS-ASYNC-JOB, the Requester SHALL include the `Prefer: respond-async` request header per the HL7 FHIR R4 Asynchronous Request Pattern.

<div markdown="1" class="stu-note">
**Editorial Note:** The draft [Submit DIS Job OperationDefinition](OperationDefinition-submit-dis-job.html) describes this exchange. Its parameter definitions remain under review alongside the transaction text.
</div>

##### 2:3.x1.4.1.3 Expected Actions

The De-ID Manager (or Integrated De-ID Manager/De-Identifier) SHALL apply the [shared identifier and retry rules](#submission-retries). The following actions apply to a new submission.

The Manager SHALL resolve and validate the exact `DocumentReference` version and its embedded ODRL Agreement under [Data Request Authorization](volume-3-authorization.html#data-request-authorization). It SHALL evaluate the permission identified by each set and compare the requested `purpose`, `policy`, `payloadBinding`, and `payloadVersion` with the exact values approved by that permission. The Manager SHALL return HTTP 400 for a missing or malformed authorization reference, `DocumentReference`, Agreement or permission, including an Agreement identifier mismatch or an unsupported expression. It SHALL return HTTP 403 for an authenticated Requester if it cannot retrieve and verify the exact referenced `DocumentReference` revision or establish that the grant is trusted, currently effective and covers the job. The Manager SHALL return an OperationOutcome and SHALL NOT accept the job, dispatch a task, or return results.

Before accepting an asynchronous job or beginning synchronous processing, the Manager SHALL apply the [result recipient admission checks](volume-3-authorization.html#job-result-recipient).

The Manager SHALL obtain the Policy `DocumentReference` through [inline delivery or Manager resolution](volume-3-policy.html#3pxx14-policy-delivery-and-validation). Before acceptance or synchronous execution, the Manager SHALL apply the [deployment signature requirements](volume-3-contract-rules.html#document-signatures) to the authorization and policy `DocumentReference` artifacts and their detached `Provenance` signatures.

The Manager SHALL perform four-point policy validation for every payload set:

1. **Authorization consistency** — verify that the declared policy canonical URL and version match the exact policy approved in the evaluated Data Request Authorization permission.
2. **Structure (Content conformance)** — verify the `DocumentReference` and decoded ODRL Set against the applicable DIS profiles.
3. **Currency** — verify that the policy has not expired or been revoked.
4. **Integrity** — verify that the obtained rules are the exact content bound to the approved version under the [policy validation rules](volume-3-policy.html#3pxx132-policy-validation). Verify any required detached `Provenance` signature (`policySignature` for inline delivery, or deployment-required signatures in both delivery modes) under the same deployment rules.

If any point of the four-point policy validation fails, the Manager SHALL reject the job with an OperationOutcome describing the failure point.

The Manager SHALL verify that all approved policies declare the same reversibility mode before accepting an asynchronous job or beginning synchronous execution. If the modes differ, the Manager SHALL reject the job with an OperationOutcome before dispatching any tasks.

When reversible mode is selected, the Manager SHALL use a supplied `lookupTable` for rules selecting lookup-backed replacement. For Manager-managed salted hashing, the Manager SHALL create or maintain and persist the mapping needed for reversal. Where the policy selects AES-FF1, the Manager SHALL validate the configuration, capability and key availability as specified in the [AES-FF1 binding](draft-encryption-based-pseudonymization.html) before acceptance or synchronous processing. It SHALL reject a payload set that combines an encryption rule with a supplied `lookupTable`. The Manager SHALL reject a supplied table in irreversible mode. The approved policy SHALL authorize lookup-backed replacement for the affected identifiers. The Manager SHALL reject incompatible policy and table combinations without changing the approved rules.

Before accepting a job with a supplied table, the Manager SHALL resolve and validate the [lookup document and its content](volume-3-lookup-tables.html#protected-lookup-tables). It SHALL verify authorization for both metadata and content retrieval, check scope and key uniqueness, and verify coverage of identifiers available at admission. The Manager SHALL record the `masterIdentifier`, metadata version when available, and SHA-256 digest of the exact decoded bytes in protected job state. The Manager SHALL use one content snapshot throughout the job and its retries. It SHALL use version-specific URLs where supported and otherwise hold a protected snapshot. `Attachment.hash` does not replace this SHA-256 check.

An unavailable, ambiguous, unauthorized or invalid table, including changed bytes under the same `masterIdentifier`, SHALL cause rejection before acceptance or terminal job failure if detected afterward. A missing required mapping SHALL have the same result. The Manager SHALL report a failure of an accepted asynchronous job through ITI-x4. It SHALL NOT add missing entries, generate substitutes, disclose source identifiers in error responses, or release partial results. Temporary copies SHALL be deleted at job termination unless Manager retention is explicitly authorized. The Requester's authoritative table remains under the repository's custody.

The Manager SHALL verify that the same data request authorization covers every set and approves the policy named for each set. Before dispatch, the Manager SHALL verify that each set can be processed using the requested binding and version, its approved policy, and a supported manifest format. Each plan applies to one ruleSet and one payload set. For each set, the Manager compiles or validates the assigned policy for that set's binding and version. It uses the [assignment correlation rules](#assignment-correlation) to associate tasks, results, and evidence with the job and its payload sets. Where outputs depend on consistent identifiers across sets, the selected bindings and approved policies SHALL define the linkage and validation contract before the Manager accepts the job.

The Manager SHALL verify that the data request authorization covers the identified processing target set, including the resources or files listed in a manifest. It SHALL check that references are resolvable and use the [input retrieval and failure rules](volume-3-fhir-delivery.html#referenced-input-authorization).

The Manager SHALL apply the [DPV–ODRL compilation requirements](volume-3-execution-plan.html#compilation-and-evidence) to each verified assignment before dispatch. Select the DPV Category Mapping for the assigned FHIR release and manifest format. If the mapping cannot cover the required targets, the Manager SHALL fail compilation before dispatch.

The Manager SHALL verify that the policy's linkage scope is authorized for the job and resolve it before dispatch. For a job-level scope it SHALL bind a unique scope identifier to the job and reuse it on retries. A supplied job-level table may provide that identifier when it can be bound to this job only. The Manager SHALL copy the resolved scope into each salted hash or encryption rule and check a supplied table against its authorized scope.

The Manager SHALL dispatch de-identification tasks to one or more De-Identifiers via ITI-x3, or execute the plan internally if it is an Integrated De-ID Manager/De-Identifier. The Manager SHALL dispatch only to a De-Identifier that meets the [reversibility option and processing capability checks](volume-3-fhir-addressing.html#fhir-processing-capabilities).

<a name="staged-job-execution"> </a>

**Stage execution.**

The Manager SHALL dispatch each stage after validating all results from the preceding stage. A later stage SHALL receive the validated outputs from the preceding stage, together with any unchanged resources needed for its authorized input set. It SHALL NOT receive the original versions of transformed resources or the preceding stage's protected mappings unless separately required and authorized for its task. The last stage's validated output, including unchanged resources, is the basis for the released set.

Within a stage, the Manager SHALL process ruleSets in the listed order for any input resource governed by more than one ruleSet. Each subsequent ruleSet receives the latest validated version of that resource. The Manager MAY run tasks concurrently on disjoint inputs when their transformations cannot affect each other's references or results. If it cannot determine an unambiguous input or final result, it SHALL reject the plan before dispatch. When `stages` is absent, apply the same rules in one stage using the order of `ruleSets`.

For standalone execution, the Integrated actor follows the same stage and ruleSet order in its local workflow.

In synchronous mode, the Manager SHALL return de-identified output and provenance evidence in the response upon completion of all tasks.

In asynchronous mode (DIS-ASYNC-JOB), the Manager SHALL return a job handle in the response. The Requester retrieves output and evidence using ITI-x4.

#### 2:3.x1.4.2 Submit De-Identification Job Response Message

##### 2:3.x1.4.2.1 Trigger Events

For synchronous processing, the Manager sends the response when the result or failure is determined. Before accepting an asynchronous job, the Manager SHALL validate the authorization, perform the four policy checks for every set, and complete the other checks this transaction requires at admission. It returns HTTP 202 on acceptance and reports subsequent processing failures through ITI-x4.

##### 2:3.x1.4.2.2 Message Semantics

The De-ID Manager (or Integrated De-ID Manager/De-Identifier) returns one of the HTTP status codes described below.

**200 OK — Synchronous success.** The response body is an HL7 FHIR R4 `Parameters` resource. Table 2:3.x1.4.2.2-1 lists the output parameters.

<p id="t3.x1.4.2.2-1" class="tableTitle"><strong>Table 2:3.x1.4.2.2-1: ITI-x1 Response Output Parameters (200 OK)</strong></p>

| Parameter | Cardinality | Type | Description |
|-----------|-------------|------|-------------|
| `payloadResult` | 1..* | Group | De-identified [payload set](#grouped-payload-parameters) with evidence for that set |
| `validationStatus` | 1..1 | code | Overall validation outcome for the job |
{: .grid}

<a name="job-result-release"> </a>

The Manager SHALL return one `payloadResult` per submitted `setId`, with the corresponding binding, version, and result package containing the manifest and evidence. Before making a result available, the Manager SHALL verify that all sets have completed and passed validation and that the actual caller is entitled to receive the complete result under the [current grant and recipient checks](volume-3-authorization.html#job-result-recipient). This requirement applies to the result response and to any manifest or result service the response references. The Manager SHALL apply the [deployment rules for supporting document disclosure](volume-3-contract-rules.html#document-signatures) to the job result. A failed set fails the job without recipient-facing results from any set. For a distributed result set that uses multiple stages, the Manager SHALL include [staged release evidence](volume-3-evidence.html#staged-release-evidence) in the set's result package.

**202 Accepted — Asynchronous accepted (DIS-ASYNC-JOB).** The response body is empty. The `Content-Location` response header contains the polling URL for use with ITI-x4.

**400 Bad Request.** The response body is an HL7 FHIR R4 `OperationOutcome` describing the malformed request.

**401 Unauthorized / 403 Forbidden.** Apply the [shared authorization denial rules](#transaction-authorization).

**422 Unprocessable Entity.** The response body is an HL7 FHIR R4 `OperationOutcome` identifying the failed policy validation point, reporting that the approved policies declare different reversibility modes, indicating that the requested asynchronous mode is unavailable, or reporting that the requested AES-FF1 configuration or scoped key version is unavailable for an assigned operation.

**500 Internal Server Error.** The response body is an HL7 FHIR R4 `OperationOutcome` describing the server error.

<div markdown="1" class="stu-note">
**Editorial Note:** The draft [Submit DIS Job OperationDefinition](OperationDefinition-submit-dis-job.html) describes this exchange. Its parameter definitions remain under review alongside the transaction text.
</div>

<a name="job-result-acceptance"> </a>

##### 2:3.x1.4.2.3 Expected Actions

Upon receipt of a Submit De-Identification Job Response, the De-Identification Requester SHALL inspect the response status.

In synchronous mode, on a successful response, the Requester SHALL apply the [result package and evidence checks](volume-3-fhir-delivery.html#result-evidence-placement) before accepting the output. For a distributed staged result, it SHALL also apply the [staged release evidence checks](volume-3-evidence.html#staged-release-evidence). On an error response, the Requester SHALL inspect the OperationOutcome and SHALL NOT treat the failed response as valid de-identified output.

In asynchronous mode (DIS-ASYNC-JOB), on a 202 Accepted response, the Requester SHALL retain the job handle and SHALL proceed to poll for output using ITI-x4.

### 2:3.x1.5 CapabilityStatement Resource

The [De-ID Manager](CapabilityStatement-DIS-Manager.html) and [Integrated De-ID Manager/De-Identifier](CapabilityStatement-DIS-Integrated.html) implementing this transaction SHALL provide a CapabilityStatement Resource as described in [ITI TF-2: Appendix Z.3](https://profiles.ihe.net/ITI/TF/Volume2/ch-Z.html#z.3-capabilitystatement-resource) indicating that the `$submit-dis-job` operation is implemented. An externally invoked Integrated actor SHALL also include the [separate reversibility and processing declarations](volume-3-fhir-addressing.html#fhir-processing-capabilities).

The [De-Identification Requester](CapabilityStatement-DIS-Requester.html) implementing this transaction SHALL provide a CapabilityStatement Resource indicating that it can invoke the `$submit-dis-job` operation.

### 2:3.x1.6 Security Considerations

See [DIS Security Considerations](volume-1.html#security-considerations).

#### 2:3.x1.6.1 Security Audit Considerations

The De-Identification Requester and the De-ID Manager (or Integrated De-ID Manager/De-Identifier) SHALL record an audit event for each ITI-x1 transaction. The audit event SHALL identify the Requester, the Manager, the policy identifier, the processing target(s), and the job outcome (success, rejection, or failure). Implementations SHOULD use [IHE Basic Audit Log Patterns (BALP)](https://profiles.ihe.net/ITI/BALP/) via the [DIS Job Transaction AuditEvent](StructureDefinition-DIS-JobAuditEvent.html) profile (see the [UC-1 Manager ITI-x1 AuditEvent example](AuditEvent-dis-audit-uc1-iti-x1-manager.html)) for structured audit event representation. Where the job correlates to an external dataspace transfer, implementations SHOULD also record the upstream `agreementId` (such as from `Task.input[authorization].valueReference.identifier` or `dis:sourcePermit`) and associated transfer identifier in `AuditEvent.entity`. Assign an opaque correlation identifier at submission so that accepted and rejected requests can both be audited. Use that identifier or a protected audit linkage to correlate later task evidence through the [Manager's assignment association](#assignment-correlation). Audit entries SHALL exclude signed URLs, confidential salts, and lookup content.

<a name="23x3-submit-de-identification-task-iti-x3"> </a>

## 2:3.x3 Submit De-Identification Task [ITI-x3]

### 2:3.x3.1 Scope

The Submit De-Identification Task transaction is used by the De-ID Manager to dispatch a de-identification task for one ruleSet to a De-Identifier. Each task conveys the compiled execution plan rules for one ruleSet, a payload set identifying the processing targets, and a protected lookup-table reference when the assigned rules require one. The De-Identifier verifies capability compatibility, applies the execution plan rules to the processing target, produces de-identified output conforming to the declared payload binding and version, and returns the output with provenance evidence. The transaction supports both synchronous and asynchronous response modes. This transaction does not apply to the Integrated De-ID Manager/De-Identifier.

See the informative example of [dispatching separate clinical and imaging tasks for one job](draft-native-payload-bindings.html#task-dispatch).

### 2:3.x3.2 Actors Roles

Table 2:3.x3.2-1 lists the actors and their roles in this transaction.

<p id="t3.x3.2-1" class="tableTitle"><strong>Table 2:3.x3.2-1: ITI-x3 Actor Roles</strong></p>

| Actor | Role |
|-------|------|
| [De-ID Manager](volume-1.html#de-id-manager) | Initiates the task dispatch, providing compiled execution plan rules, a processing target reference, and a lookup-table reference when required |
| [De-Identifier](volume-1.html#de-identifier) | Receives the task, verifies capability compatibility, applies the execution plan rules to the processing target, and returns de-identified output and evidence |
{: .grid}

### 2:3.x3.3 Referenced Standards

- [W3C ODRL 2.2](https://www.w3.org/TR/odrl-model/) — DIS authorization and transformation content
- [HL7 FHIR R4]({{site.data.fhir.path}}) — HL7 FHIR Release 4.0.1
- [HL7 FHIR R4 RESTful API]({{site.data.fhir.path}}http.html) — FHIR RESTful interactions
- [HL7 FHIR R4 Operations]({{site.data.fhir.path}}operations.html) — FHIR operation framework
- [HL7 FHIR R4 Task]({{site.data.fhir.path}}task.html) — work-order request
- [HL7 FHIR R4 Parameters]({{site.data.fhir.path}}parameters.html) — successful operation result envelope
- [HL7 FHIR R4 DocumentReference]({{site.data.fhir.path}}documentreference.html) — execution plan carrier
- [HL7 FHIR R4 Provenance]({{site.data.fhir.path}}provenance.html) — cryptographic signature attestation and de-identification evidence
- [HL7 FHIR R4 OperationOutcome]({{site.data.fhir.path}}operationoutcome.html) — error reporting

### 2:3.x3.4 Interactions and Messages

Figure 2:3.x3.4-1 shows the interaction for the Submit De-Identification Task transaction. The synchronous flow is shown. In asynchronous mode (DIS-ASYNC-TASK), the De-Identifier returns a 202 Accepted response with a task handle; the Manager retrieves output and evidence using ITI-x7.

<p><a href="dis-iti-x3-interactions.png"><img src="dis-iti-x3-interactions.png" alt="ITI-x3 submit de-identification task interaction diagram" width="607" style="max-width: 100%; height: auto;" /></a></p>

**Figure 2:3.x3.4-1: ITI-x3 Interaction Diagram**

#### 2:3.x3.4.1 Submit De-Identification Task Request Message

##### 2:3.x3.4.1.1 Trigger Events

The De-ID Manager sends a Submit De-Identification Task Request for each ruleSet after successfully validating the policy and compiling the execution plan. Before dispatching, the Manager SHALL verify the [reversibility option and processing capabilities](volume-3-fhir-addressing.html#fhir-processing-capabilities) of the De-Identifier.

##### 2:3.x3.4.1.2 Message Semantics

The De-ID Manager SHALL invoke the `$submit-dis-task` operation using `POST [base]/$submit-dis-task`. The request SHALL use `Content-Type: application/fhir+json`.

The request body SHALL be a FHIR R4 `Task` conforming to the [De-Identification Task profile](StructureDefinition-DIS-DeIdentificationTask.html) with `intent = order` and `status = requested`. The coded inputs identify the assigned set and execution instructions.

<p id="t3.x3.4.1.2-1" class="tableTitle"><strong>Table 2:3.x3.4.1.2-1: ITI-x3 Task Submission Inputs</strong></p>

| Input code | Cardinality | Value | Description |
|------------|-------------|-------|-------------|
| `payload-set` | 1..1 | `valueAttachment` with [DIS Payload Set Metadata](StructureDefinition-dis-payload-set.html) on the input | [Verified manifest](volume-3-payload-bindings.html#assigned-input-verification) for the assigned set or subset |
| `execution-plan` | 1..1 | `valueReference` | Version-specific reference (`/DocumentReference/{id}/_history/{vid}`) to the [DIS Execution Plan](StructureDefinition-DIS-ExecutionPlan.html) `DocumentReference` for this ruleSet, including the [source policy identity](volume-3-execution-plan.html#execution-plan-source-policy) |
| `rule-set-id` | 1..1 | `valueString` | RuleSet from the source policy that this assignment executes |
| `stage-id` | 0..1 | `valueString` | Required when the source policy declares staged execution |
| `lookup-table` | 0..1 | `valueReference` | Protected lookup table restricted to the assignment |
| `reversibility-mode` | 1..1 | `valueCode` | The job's reversibility mode, either `irreversible` or `reversible` |
{: .grid}

The Manager SHALL preserve the job's `setId`, binding, and version for the assigned inputs. It MAY change the delivery of the same authorized content. Any assigned lookup table is sent in its own protected input.

<a name="assignment-correlation"></a>

**Assignment correlation and disclosure.** Before dispatching ITI-x3, the Manager SHALL record a protected association between the [scoped job submission identifier](#submission-retries) and the scoped task submission identifier. The association SHALL identify the assigned De-Identifier, `setId`, `rule-set-id`, and `stage-id` when present. The Manager SHALL associate any returned polling URL with that assignment. It SHALL use this association to correlate synchronous responses, polls, recovery, failures, cancellation, and task evidence to the correct job. A `setId` identifies a payload set within one job. The Manager SHALL use the job and assignment context when different jobs reuse a `setId`.

The Manager SHALL limit job information disclosed in ITI-x3 to the assigned manifest and execution inputs, the source policy identity in the execution plan, and an optional authorized parent identifier. It SHALL withhold the job submission body, the job polling URL, the data request authorization, the approved policy artifact, and details of other assignments. The De-Identifier uses the source policy identity in the plan for evidence and executes the assigned plan.

When the applicable authorization permits the assigned De-Identifier to receive a parent identifier, the Manager MAY provide `Task.partOf` as a [logical reference]({{site.data.fhir.path}}references.html#logical) to the FHIR R4 `Task` representing the parent job. If present, `partOf.identifier` SHALL carry a Manager-assigned opaque system and value scoped to that job and De-Identifier. The Manager SHALL preserve its association with the parent job and SHALL NOT reuse the alias for another job or share it with another De-Identifier. The De-Identifier SHALL accept an otherwise valid assignment with or without this identifier. It MAY use an authorized alias and the supplied stage identifier to correlate its own assignments. The alias confers no access to the parent job and is independent of the task identifier and polling URL. ITI-x3 submissions exclude `Task.basedOn` and `Task.groupIdentifier`.

The De-ID Manager SHALL set the `reversibility-mode` input in every ITI-x3 submission to the job's reversibility mode. The De-Identifier SHALL apply the supplied mode.

When using `lookup-table`, the Manager SHALL dispatch only a protected reference to a document with the entries needed for the assigned task. If the source contains additional entries, the Manager SHALL create a [task-scoped lookup document](volume-3-lookup-tables.html#protected-lookup-tables) and track its correlation to the pinned source. The De-Identifier's credentials SHALL NOT grant access to the unrestricted table in that case. The Manager SHALL delete derived task artifacts at termination unless retention is explicitly authorized.

To request asynchronous task processing when both actors support DIS-ASYNC-TASK, the Manager SHALL include the `Prefer: respond-async` request header per the HL7 FHIR R4 Asynchronous Request Pattern.

<div markdown="1" class="stu-note">
**Editorial Note:** The draft [Submit DIS Task OperationDefinition](OperationDefinition-submit-dis-task.html) describes this exchange. Its parameter definitions remain under review alongside the transaction text.
</div>

<a name="iti-x3-task-validation"> </a>

##### 2:3.x3.4.1.3 Expected Actions

The De-Identifier SHALL apply the [shared identifier and retry rules](#submission-retries). The following actions apply to a new submission.

Upon receipt of a Submit De-Identification Task Request, the De-Identifier SHALL perform the following actions.

Before accepting an asynchronous task or beginning synchronous processing, the De-Identifier SHALL resolve the Execution Plan `DocumentReference`, validate the decoded ODRL Set under the [execution plan binding](volume-3-execution-plan.html#3pxx212-execution-plan-json-structure-and-rule-evaluation), and compare its rule-set ID, stage ID, set ID, payload binding and payload version with the task. It SHALL verify that the resolved plan matches the referenced resource revision, that its `masterIdentifier` matches the Set revision `uid`, and that it identifies the authenticated Manager and the assigned De-Identifier. It SHALL apply the [deployment signature requirements](volume-3-contract-rules.html#document-signatures) to the Execution Plan `DocumentReference` and any associated detached `Provenance` signature. It SHALL verify that the plan's source IRI binds to the submitted manifest under the [assigned input verification rules](volume-3-payload-bindings.html#assigned-input-verification). It SHALL return HTTP 400 and an R4 OperationOutcome for an invalid or inconsistent plan, including a manifest identity mismatch. For `encrypt`, it SHALL validate the pinned configuration, namespace and locally authorized key version before accepting the task. Unavailable configuration support or key material produces HTTP 422 and an R4 OperationOutcome for an otherwise valid and authorized submission.

For a DPV–ODRL execution plan, the De-Identifier SHALL verify that the [pinned mapping revision](volume-3-execution-plan.html#compilation-and-evidence) is recognized and applies to the assigned payload binding and release before processing.

Before accepting the task, the De-Identifier SHALL verify the task's reversibility mode separately from its processing combination, required actions and parameters under the [FHIR processing capability rules](volume-3-fhir-addressing.html#fhir-processing-capabilities). For DIS-FHIR-Payload, use the assigned input manifest format as the result manifest format for this check. The De-Identifier SHALL reject an otherwise valid assignment that requires an unsupported mode, combination, action or parameter with HTTP 422 and an R4 OperationOutcome.

The De-Identifier SHALL retrieve the assigned processing targets using the [retrieval authorization rules](volume-3-fhir-delivery.html#referenced-input-authorization). It SHALL verify the [assigned input content](volume-3-payload-bindings.html#assigned-input-verification) and the declared payload release before transformation. It SHALL apply the plan's selectors only within the verified assigned manifest.

The De-Identifier SHALL apply supplied patient mappings or generate patient pseudonyms according to the execution plan. For `encrypt`, it SHALL apply the [AES-FF1 binding](draft-encryption-based-pseudonymization.html) and SHALL NOT return a generated lookup table for those identifiers. It SHALL obtain and validate the deployment-provisioned salt for each salted hash rule before transformation. A missing or invalid salt SHALL fail the task without partial output.

When the `lookup-table` input is present, the De-Identifier SHALL resolve and validate the assigned protected DocumentReference and pin its exact content as specified in the [protected lookup table rules](volume-3-lookup-tables.html#protected-lookup-tables). Retrieval or pinning failure SHALL fail the task. It SHALL use only its supplied entries for lookup-backed replacement, SHALL fail a task with a missing required entry without returning partial output, and SHALL delete all task-local copies at task termination. It SHALL NOT delete the authoritative source repository document. It SHALL NOT generate fallback mappings. The Manager SHALL withhold all job output on such a task failure.

The De-Identifier SHALL apply the execution plan rules to the processing target in full. Partial execution is not permitted. If any rule cannot be applied, the De-Identifier SHALL reject the task with an OperationOutcome and SHALL NOT produce partial output.

The De-Identifier SHALL produce de-identified output conforming to the declared payload binding and version. When a reversible Manager-managed task generates patient identifier mappings through salted hashing, the De-Identifier SHALL return a protected `generatedLookupTable` under the [protected lookup table rules](volume-3-lookup-tables.html#protected-lookup-tables). An irreversible task SHALL NOT return a generated lookup table. The Manager SHALL validate and retain generated mappings before job release and exclude them from recipient-facing responses.

The De-Identifier SHALL produce provenance evidence containing at minimum the nine elements in the [de-identification evidence baseline](volume-3-evidence.html#evidence-baseline). Evidence SHALL faithfully record the transformation decisions made during task execution.

The De-Identifier SHALL delete task-local copies of identity-linking material at termination. Deployment-managed salts follow the authorized scope lifecycle.

In synchronous mode, the De-Identifier SHALL return de-identified output and evidence in the response upon task completion.

In asynchronous mode (DIS-ASYNC-TASK), the De-Identifier SHALL return a task handle in the response. The Manager retrieves output and evidence using ITI-x7.

#### 2:3.x3.4.2 Submit De-Identification Task Response Message

##### 2:3.x3.4.2.1 Trigger Events

For synchronous processing, the De-Identifier sends the response when the result or failure is determined. Before accepting an asynchronous task, it SHALL validate the Task body, verify the caller's authority to submit the assignment, and check that the exchange mode, payload binding, and declared version are supported. It returns HTTP 202 on acceptance. The De-Identifier SHALL complete the plan validation and submitted manifest identity checks in the [expected actions](#iti-x3-task-validation) before acceptance. Retrieval and verification of hosted input content may continue after acceptance. The De-Identifier reports failures detected after acceptance through ITI-x7.

##### 2:3.x3.4.2.2 Message Semantics

The De-Identifier returns one of the HTTP status codes described below.

**200 OK — Synchronous success.** The response body is an HL7 FHIR R4 `Parameters` resource. Table 2:3.x3.4.2.2-1 lists the output parameters.

<p id="t3.x3.4.2.2-1" class="tableTitle"><strong>Table 2:3.x3.4.2.2-1: ITI-x3 Response Output Parameters (200 OK)</strong></p>

| Parameter | Cardinality | Type | Description |
|-----------|-------------|------|-------------|
| `payloadResult` | 1..1 | Group | De-identified [payload set](#grouped-payload-parameters) with evidence for that set |
| `generatedLookupTable` | 0..1 | DocumentReference | Inline DIS-LookupTable with generated patient identifier mappings. Required when reversible Manager-managed hashing generates patient mappings. Protected output to the Manager. |
| `validationStatus` | 1..1 | code | Per-task validation outcome |
{: .grid}

The De-Identifier SHALL return one `payloadResult` matching the dispatched `setId`, binding, and version, with its evidence. For DIS-FHIR-Payload, the result `manifestFormat` SHALL match the assigned input manifest format. The Manager SHALL reject a task result with a different manifest format. This rule also applies to ITI-x7 success.

**202 Accepted — Asynchronous accepted (DIS-ASYNC-TASK).** The response body is empty. The `Content-Location` response header contains the URL for ITI-x7 polling and cancellation.

**400 Bad Request.** The response body is an R4 `OperationOutcome` describing the malformed or nonconforming task submission.

**401 Unauthorized / 403 Forbidden.** Apply the [shared authorization denial rules](#transaction-authorization).

**422 Unprocessable Entity.** The response body is an HL7 FHIR R4 `OperationOutcome` indicating that the task's reversibility mode, processing combination, required transformation actions or parameters fall outside the De-Identifier's declared capabilities or that asynchronous processing is unavailable.

**500 Internal Server Error.** The response body is an HL7 FHIR R4 `OperationOutcome` describing the execution failure. No partial output is returned.

<div markdown="1" class="stu-note">
**Editorial Note:** The draft [Submit DIS Task OperationDefinition](OperationDefinition-submit-dis-task.html) describes this exchange. Its parameter definitions remain under review alongside the transaction text.
</div>

##### 2:3.x3.4.2.3 Expected Actions

Upon receipt of a Submit De-Identification Task Response, the De-ID Manager SHALL inspect the response status.

In synchronous mode, on a successful response, the Manager SHALL validate and retain any required protected mapping output before release. The Manager SHALL accept the de-identified output and evidence for assembly into the job response to the Requester.

On a definitive ITI-x3 rejection or processing failure, the Manager SHALL inspect the OperationOutcome and withhold job output. It SHALL report the failure on ITI-x1 for a synchronous job or through ITI-x4 for an accepted asynchronous job. An uncertain ITI-x3 submission follows the [recovery rules](#submission-retries), including [outcome classification](#synchronous-task-recovery) for a synchronous assignment. If the Manager has accepted job cancellation, the [job cancellation rules](#job-cancellation) determine the job outcome and require withholding all output.

In asynchronous mode (DIS-ASYNC-TASK), on a 202 Accepted response, the Manager SHALL retain the task handle and SHALL proceed to retrieve output using ITI-x7.

### 2:3.x3.5 CapabilityStatement Resource

The [De-Identifier capability requirements](CapabilityStatement-DIS-De-Identifier.html) identify the system-level operation. A De-Identifier implementing this transaction SHALL declare `$submit-dis-task`, its supported reversibility options and its processing combinations on its implementation CapabilityStatement. The [FHIR processing capability rules](volume-3-fhir-addressing.html#fhir-processing-capabilities) define the action and reversibility checks. The implementation SHALL document parameter restrictions, date-shift derivation support and any separately negotiated protected transformation inputs in the CapabilityStatement documentation for the operation. A De-Identifier advertising `action = encrypt` SHALL separately declare support for the reversible option and list each supported immutable configuration IRI in the processing entry’s `encryptionConfiguration`. The Manager SHALL use `encrypt` only for reversible assignments and SHALL match the exact IRI in the selected processing entry. Key versions are confirmed under the [AES-FF1 binding](draft-encryption-based-pseudonymization.html).

The De-ID Manager implementing this transaction SHALL provide a CapabilityStatement Resource indicating that it can invoke the `$submit-dis-task` operation.

### 2:3.x3.6 Security Considerations

See [DIS Security Considerations](volume-1.html#security-considerations).

#### 2:3.x3.6.1 Security Audit Considerations

The De-ID Manager and the De-Identifier SHALL record an audit event for each ITI-x3 transaction. The audit event SHALL identify the Manager, the De-Identifier, the ruleSet identifier, the payload binding and version, and the task outcome. The stage identifier SHALL also be recorded when the source policy declares staged execution. The audit event SHALL NOT include confidential salts or other protected transformation material. Implementations SHOULD use [IHE BALP](https://profiles.ihe.net/ITI/BALP/) via the [DIS Task Transaction AuditEvent](StructureDefinition-DIS-TaskAuditEvent.html) profile (see the [UC-2 De-Identifier ITI-x3 AuditEvent example](AuditEvent-dis-audit-uc2-iti-x3-deidentifier.html)) for structured audit event representation.

<a name="23x4-retrieve-job-output-iti-x4"> </a>

## 2:3.x4 Retrieve Job Output [ITI-x4]

### 2:3.x4.1 Scope

The Retrieve Job Output transaction is used by the De-Identification Requester to retrieve the status and output of a previously submitted asynchronous de-identification job. The Requester polls the De-ID Manager (or Integrated De-ID Manager/De-Identifier) using the job handle received in the ITI-x1 202 Accepted response. The Manager returns the current job status, and when the job is complete, returns the de-identified output and provenance evidence. The Requester can also request cancellation of the asynchronous job using that handle. This transaction is required when the Asynchronous Job Processing Option (DIS-ASYNC-JOB) is declared.

See the informative example of [retrieving both result sets or reporting a failure of the job](draft-native-payload-bindings.html#results-and-release).

### 2:3.x4.2 Actors Roles

Table 2:3.x4.2-1 lists the actors and their roles in this transaction.

<p id="t3.x4.2-1" class="tableTitle"><strong>Table 2:3.x4.2-1: ITI-x4 Actor Roles</strong></p>

| Actor | Role |
|-------|------|
| [De-Identification Requester](volume-1.html#de-identification-requester) | Initiates polling or requests job cancellation using the handle received from ITI-x1 |
| [De-ID Manager](volume-1.html#de-id-manager) | Returns job status, de-identified output, and evidence on polling, and handles job cancellation requests |
| [Integrated De-ID Manager/De-Identifier](volume-1.html#integrated-de-id-manager-de-identifier) | Acts as Responder in place of the De-ID Manager when ITI-x1 and DIS-ASYNC-JOB are both supported |
{: .grid}

### 2:3.x4.3 Referenced Standards

- [HL7 FHIR R4]({{site.data.fhir.path}}) — HL7 FHIR Release 4.0.1
- [HL7 FHIR R4 Asynchronous Request Pattern]({{site.data.fhir.path}}async.html) — async processing pattern
- [HL7 FHIR R4 OperationOutcome]({{site.data.fhir.path}}operationoutcome.html) — error reporting
- [HL7 Bulk Data Access IG](https://hl7.org/fhir/uv/bulkdata/) — bulk data manifest and NDJSON conventions (when processing cohort jobs)

### 2:3.x4.4 Interactions and Messages

Figure 2:3.x4.4-1 shows the interaction for the Retrieve Job Output transaction, including the three possible response states.

<p><a href="dis-iti-x4-interactions.png"><img src="dis-iti-x4-interactions.png" alt="ITI-x4 retrieve job output interaction diagram" width="734" style="max-width: 100%; height: auto;" /></a></p>

**Figure 2:3.x4.4-1: ITI-x4 Interaction Diagram**

#### 2:3.x4.4.1 Retrieve Job Output Request Message

##### 2:3.x4.4.1.1 Trigger Events

The De-Identification Requester sends a Retrieve Job Output Request to poll the status of an asynchronous job. The Requester SHALL reference the job handle received in the ITI-x1 202 Accepted response. The Requester SHOULD respect any retry-after guidance returned in a prior polling response before sending a subsequent request.

##### 2:3.x4.4.1.2 Message Semantics

The De-Identification Requester SHALL poll using `GET [Content-Location]`, where `[Content-Location]` is the URL received in the `Content-Location` response header of the ITI-x1 `202 Accepted` response.

The request body is empty.

The caller SHALL include credentials authenticating the original Requester or an explicitly authorized retrieval delegate.

##### 2:3.x4.4.1.3 Expected Actions

Upon receipt of a Retrieve Job Output Request, the De-ID Manager (or Integrated De-ID Manager/De-Identifier) SHALL return the current status of the referenced job.

For accepted cancellation, the Manager SHALL apply the [shared cancellation responses](#asynchronous-cancellation). The Manager SHALL enforce authorization on retrieval. Only the original De-Identification Requester, or an explicitly authorized delegate, SHALL be permitted to retrieve the status of a given job. Before returning or enabling access to output, the Manager SHALL apply the [current grant and recipient checks](volume-3-authorization.html#job-result-recipient). If an authenticated caller authorized to poll fails these release checks, the Manager SHALL return HTTP 403 with an R4 `OperationOutcome` and withhold every set, its evidence and download access from that caller.

When the job is still in progress, the Manager SHALL indicate in-progress status and SHOULD include retry-after guidance to help the Requester pace its polling.

When the job is complete, the Manager SHALL return the de-identified output and provenance evidence under the [polling lifecycle](#asynchronous-polling-lifecycle) and result release rules.

When the job has failed, the Manager SHALL return error information via OperationOutcome. The Manager SHALL NOT release partial output.

#### 2:3.x4.4.2 Retrieve Job Output Response Message

##### 2:3.x4.4.2.1 Trigger Events

The De-ID Manager sends a Retrieve Job Output Response upon receipt of each poll request. The response content depends on the current state of the referenced job at the time the request is processed.

##### 2:3.x4.4.2.2 Message Semantics

The De-ID Manager (or Integrated De-ID Manager/De-Identifier) uses the HTTP polling mechanics of the draft HL7 FHIR R4 Asynchronous Request Pattern. DIS defines the deferred operation response as follows.

**202 Accepted — Job in progress.** The Manager SHOULD include `Retry-After` with the recommended polling interval in seconds. The `X-Progress` response header MAY be present with a human-readable status string. The response body is empty.

**200 OK — Job complete.** The body and release rules are identical to [ITI-x1 synchronous success](#23x1422-message-semantics), including one `payloadResult` per submitted set and `validationStatus`.

**422 Unprocessable Entity — Terminal processing failure.** On an authorized poll, the responder SHALL return an R4 `OperationOutcome` when the accepted work item has failed. It SHALL withhold every result for that work item.

**Other 4xx/5xx — Polling error.** The responder SHALL return an R4 `OperationOutcome` without a result. An invalid or unauthorized poll, an expired polling URL, or an endpoint outage does not report terminal processing failure. Apply the [shared authorization denial rules](#transaction-authorization).

##### 2:3.x4.4.2.3 Expected Actions

Upon receipt of a Retrieve Job Output Response, the De-Identification Requester SHALL inspect the response status.

On an in-progress response, the Requester SHOULD wait for the indicated retry-after period before issuing another poll request.

On a complete response, the Requester SHALL apply the same result package and evidence checks as for [ITI-x1 synchronous success](#job-result-acceptance) before accepting the output.

On an error response, the Requester SHALL inspect the OperationOutcome and SHALL NOT treat the failed response as valid de-identified output.

<a name="job-cancellation"> </a>

#### 2:3.x4.4.3 Cancel De-Identification Job

The Requester uses the [shared cancellation contract](#asynchronous-cancellation) to request cancellation of an accepted asynchronous job. The Manager SHALL authorize only the original Requester or an explicitly authorized cancellation delegate to cancel the job.

The Manager SHALL coordinate the cancellation decision with dispatch and terminal outcome publication. An assignment counts as outstanding from the point dispatch is committed until a known terminal outcome or a definitive rejection establishes that it did not start. If an original synchronous ITI-x3 submission is still in flight, the Manager SHALL reject cancellation with HTTP 409 and an R4 `OperationOutcome` and SHALL omit the `DIS-Cancellation` response header. Rejection leaves the job status, dispatch and result release rules in effect. The Requester may retry. If the original synchronous exchange has ended without a definitive response, for example after a request timeout or lost connection, the assignment is unresolved and does not prevent acceptance of cancellation of an active job. The Manager SHALL accept an authorized cancellation request for an active job when no original synchronous submission is still in flight.

On accepting cancellation, the Manager SHALL stop new dispatch and further local de-identification and SHALL block all job result release. It SHALL request ITI-x7 cancellation for each outstanding asynchronous assignment with a polling URL, including a URL it later obtains through [recovery](#submission-retries). For each synchronous assignment with an uncertain response, the Manager SHALL use [synchronous task recovery](#synchronous-task-recovery) to determine its outcome. It SHALL account for a recorded definitive rejection as an assignment that did not start.

The Manager SHALL report confirmed cancellation only after local work has stopped and each dispatched assignment has reached a known terminal state or is known not to have started. An assignment that completed or failed before cancellation was applied counts as terminal. An unconfirmed task cancellation response leaves that assignment unresolved. Once job cancellation is accepted, the Manager SHALL discard all assignment results and SHALL NOT expose their evidence or mappings to the Requester. If the confirmation interval expires with an unresolved assignment, the Manager SHALL report unconfirmed cancellation and continue to withhold all job results. It SHALL continue recovery and cancellation of outstanding assignments it can still address. If all outstanding work is accounted for while the polling URL remains available, the Manager SHALL update the cancellation outcome under the [shared cancellation response rules](#asynchronous-cancellation). An Integrated actor applies the same job rules to its local work.

### 2:3.x4.5 CapabilityStatement Resource

The De-ID Manager and Integrated De-ID Manager/De-Identifier declaring DIS-ASYNC-JOB SHALL provide a CapabilityStatement Resource as described in [ITI TF-2: Appendix Z.3](https://profiles.ihe.net/ITI/TF/Volume2/ch-Z.html#z.3-capabilitystatement-resource) declaring support for ITI-x4 polling and job cancellation as specified in the [shared capability declaration](#asynchronous-capability-declaration).

The De-Identification Requester declaring DIS-ASYNC-JOB SHALL provide a CapabilityStatement Resource declaring that it can perform ITI-x4 polling and send job cancellation requests using the same extension on its client entry.

### 2:3.x4.6 Security Considerations

See [DIS Security Considerations](volume-1.html#security-considerations).

#### 2:3.x4.6.1 Security Audit Considerations

The De-Identification Requester and the De-ID Manager (or Integrated De-ID Manager/De-Identifier) SHALL record an audit event for each ITI-x4 poll that returns a completed job. In-progress, failed, and denied polls and allowed or denied cancellation requests SHALL also generate audit events. The audit event for a completed retrieval SHALL include the job identifier and the audit correlation identifier from the de-identification evidence. Implementations SHOULD use [IHE BALP](https://profiles.ihe.net/ITI/BALP/) via the [DIS Job Transaction AuditEvent](StructureDefinition-DIS-JobAuditEvent.html) profile (see the [UC-1 Requester ITI-x4 AuditEvent example](AuditEvent-dis-audit-uc1-iti-x4-requester.html)) for structured audit event representation.

<a name="23x7-retrieve-task-output-iti-x7"> </a>

## 2:3.x7 Retrieve Task Output [ITI-x7]

### 2:3.x7.1 Scope

The Retrieve Task Output transaction is used by the De-ID Manager to retrieve the status and output of a previously dispatched asynchronous de-identification task from a De-Identifier. The Manager polls the De-Identifier using the task handle received in the ITI-x3 202 Accepted response. The De-Identifier returns the current task status, and when the task is complete, returns the de-identified output and provenance evidence. The Manager can also request cancellation of an accepted asynchronous task at the same URL. This transaction is required when the Asynchronous Task Processing Option (DIS-ASYNC-TASK) is declared. This transaction does not apply to the Integrated De-ID Manager/De-Identifier.

### 2:3.x7.2 Actors Roles

Table 2:3.x7.2-1 lists the actors and their roles in this transaction.

<p id="t3.x7.2-1" class="tableTitle"><strong>Table 2:3.x7.2-1: ITI-x7 Actor Roles</strong></p>

| Actor | Role |
|-------|------|
| [De-ID Manager](volume-1.html#de-id-manager) | Initiates polling and cancellation requests at the task URL received from ITI-x3 |
| [De-Identifier](volume-1.html#de-identifier) | Handles polling and cancellation requests and returns task status, de-identified output, and evidence upon successful completion |
{: .grid}

### 2:3.x7.3 Referenced Standards

- [HL7 FHIR R4]({{site.data.fhir.path}}) — HL7 FHIR Release 4.0.1
- [HL7 FHIR R4 RESTful API]({{site.data.fhir.path}}http.html) — FHIR RESTful interactions
- [HL7 FHIR R4 Parameters]({{site.data.fhir.path}}parameters.html) — completed task result envelope
- [HL7 FHIR R4 Provenance]({{site.data.fhir.path}}provenance.html) — de-identification evidence
- [HL7 FHIR R4 OperationOutcome]({{site.data.fhir.path}}operationoutcome.html) — error reporting

### 2:3.x7.4 Interactions and Messages

Figure 2:3.x7.4-1 shows ordinary task polling for pending, completed, and failed work.

<p><a href="dis-iti-x7-interactions.png"><img src="dis-iti-x7-interactions.png" alt="ITI-x7 retrieve task output interaction diagram" width="659" style="max-width: 100%; height: auto;" /></a></p>

**Figure 2:3.x7.4-1: ITI-x7 Interaction Diagram**

#### 2:3.x7.4.1 Retrieve Task Output Request Message

##### 2:3.x7.4.1.1 Trigger Events

The De-ID Manager sends a Retrieve Task Output Request to poll the status of an asynchronous task. The Manager SHALL reference the task handle received in the ITI-x3 202 Accepted response. The Manager SHOULD respect any retry-after guidance returned in a prior polling response before sending a subsequent request.

##### 2:3.x7.4.1.2 Message Semantics

The De-ID Manager SHALL poll using `GET [Content-Location]`, where `[Content-Location]` is the URL received in the `Content-Location` response header of the ITI-x3 `202 Accepted` response.

The request body is empty.

The Manager SHALL include authorization credentials. Before disclosing task status, result, evidence, or protected lookup material, the De-Identifier SHALL verify that the credentials authorize this Manager to retrieve this task.

##### 2:3.x7.4.1.3 Expected Actions

Upon receipt of a Retrieve Task Output Request, the De-Identifier SHALL return the current status of the referenced task. For accepted cancellation, it SHALL apply the [shared cancellation responses](#asynchronous-cancellation).

When the task is still in progress, the De-Identifier SHALL indicate in-progress status and SHOULD include retry-after guidance.

When the task is complete, the De-Identifier SHALL return the de-identified output and provenance evidence and any protected `generatedLookupTable` required by ITI-x3. It SHALL apply the [polling lifecycle](#asynchronous-polling-lifecycle).

When the task has failed, the De-Identifier SHALL return error information via OperationOutcome. The De-Identifier SHALL NOT release partial output.

#### 2:3.x7.4.2 Retrieve Task Output Response Message

##### 2:3.x7.4.2.1 Trigger Events

The De-Identifier sends a Retrieve Task Output Response upon receipt of each poll request. The response content depends on the current state of the referenced task at the time the request is processed.

##### 2:3.x7.4.2.2 Message Semantics

The De-Identifier uses the HTTP polling mechanics of the draft HL7 FHIR R4 Asynchronous Request Pattern. DIS defines the deferred operation response as follows.

**202 Accepted — Task in progress.** The De-Identifier SHOULD include `Retry-After` with the recommended polling interval in seconds. The response body is empty.

**200 OK — Task complete.** The body is identical to [ITI-x3 synchronous success](#23x3422-message-semantics), including one `payloadResult`, `validationStatus`, and the protected `generatedLookupTable` when required. The Manager SHALL exclude the generated lookup table from recipient-facing job output.

**422 Unprocessable Entity — Terminal processing failure.** On an authorized poll, the responder SHALL return an R4 `OperationOutcome` when the accepted work item has failed. It SHALL withhold every result for that work item.

**Other 4xx/5xx — Polling error.** The responder SHALL return an R4 `OperationOutcome` without a result. An invalid or unauthorized poll, an expired polling URL, or an endpoint outage does not report terminal processing failure. Apply the [shared authorization denial rules](#transaction-authorization).

##### 2:3.x7.4.2.3 Expected Actions

Upon receipt of a Retrieve Task Output Response, the De-ID Manager SHALL inspect the response status.

On an in-progress response, the Manager SHOULD wait for the indicated retry-after period before issuing another poll request.

On a complete response, if the Manager has accepted job cancellation, it SHALL apply the [job cancellation rules](#job-cancellation). Otherwise it SHALL validate and retain any required protected mapping output before release and accept the de-identified output and evidence for assembly into the job response to the Requester. The Manager SHALL NOT expose partial output to the Requester.

On an error response, the Manager SHALL inspect the OperationOutcome and any `DIS-Cancellation` header. For a cancellation outcome, it SHALL apply the [job cancellation rules](#job-cancellation). An authorization error, expired polling URL, or transient retrieval error leaves the task outcome unresolved. When ITI-x7 reports a terminal processing failure, the Manager SHALL account for the task as terminal if job cancellation has been accepted. For a terminal processing failure in a job without accepted cancellation, it SHALL withhold the job result and report the failure on ITI-x1 for a synchronous job or through ITI-x4 for an accepted asynchronous job.

<a name="task-cancellation"> </a>

#### 2:3.x7.4.3 Cancel De-Identification Task

The Manager uses the [shared cancellation contract](#asynchronous-cancellation) to cancel an accepted asynchronous task, including when propagating accepted job cancellation. The De-Identifier SHALL verify that the caller is authorized to cancel the assigned task. On accepting cancellation, the De-Identifier SHALL stop processing, apply the existing cleanup requirements for task-local material, and withhold task output, evidence, and generated mappings. It SHALL report confirmed cancellation only after the assigned work has stopped.

If the De-Identifier reports that an assignment was already terminal, the Manager SHALL use the ordinary authorized ITI-x7 poll to determine its terminal outcome. The Manager SHALL apply the job cancellation and release rules in [ITI-x4](#job-cancellation).

### 2:3.x7.5 CapabilityStatement Resource

The De-Identifier declaring DIS-ASYNC-TASK SHALL provide a CapabilityStatement Resource as described in [ITI TF-2: Appendix Z.3](https://profiles.ihe.net/ITI/TF/Volume2/ch-Z.html#z.3-capabilitystatement-resource) declaring support for ITI-x7 polling and task cancellation as specified in the [shared capability declaration](#asynchronous-capability-declaration).

The De-ID Manager declaring DIS-ASYNC-TASK SHALL provide a CapabilityStatement Resource declaring that it can perform ITI-x7 polling and send task cancellation requests using the same extension on its client entry.

### 2:3.x7.6 Security Considerations

See [DIS Security Considerations](volume-1.html#security-considerations).

#### 2:3.x7.6.1 Security Audit Considerations

The De-ID Manager and the De-Identifier SHALL audit completed, failed, and denied ITI-x7 polls and allowed or denied cancellation requests. Ordinary in-progress polls SHOULD be logged and MAY be recorded at a reduced frequency. The audit event SHALL NOT include confidential salts or other protected transformation material. Implementations SHOULD use [IHE BALP](https://profiles.ihe.net/ITI/BALP/) via the [DIS Task Transaction AuditEvent](StructureDefinition-DIS-TaskAuditEvent.html) profile for structured audit event representation.
