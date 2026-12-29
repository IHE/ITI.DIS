<div id="data-request-authorization"> </div>
<div id="3pxx6-data-request-authorization"> </div>
<div id="3pxx1-data-request-authorization"> </div>

This section defines the organizational grant, how the De-ID Manager establishes coverage for a job, and who may receive the result. [ITI-x1](volume-2.html#23x1-submit-de-identification-job-iti-x1) specifies admission and [ITI-x4](volume-2.html#23x4-retrieve-job-output-iti-x4) specifies asynchronous retrieval.

<div id="data-request-authorization-contract"> </div>
<div id="3pxx61-data-request-authorization-contract"> </div>
<div id="3pxx11-data-request-authorization-contract"> </div>

## 3:PXX.1.1 Data Request Authorization DocumentReference

The [DIS Data Request Authorization](StructureDefinition-DIS-DataRequestAuthorization.html) `DocumentReference` carries the organizational grant used by ITI-x1. The Requester SHALL supply an absolute HTTPS FHIR version-specific reference ending in `/DocumentReference/{id}/_history/{vid}` in `Task.input[authorization].valueReference.reference`, and MAY include `valueReference.identifier` (`system = urn:ietf:rfc:3986`) carrying the Agreement `uid` or an opaque upstream dataspace `agreementId` for audit correlation. DIS does not model a full Dataspace Protocol `ContractAgreement`. The Manager SHALL verify that the resolved `DocumentReference`'s `id` and `meta.versionId` match the reference, and that a trusted authority issued the embedded Agreement for the stated assigner. An amended Agreement SHALL have a new `uid` and a new version-specific reference. The same `uid` SHALL identify the same issued Agreement bytes. See the [decoded ODRL Agreement example](examples-odrl.html#decoded-authorization-example). Apply the [shared document signature rules](volume-3-contract-rules.html#document-signatures) using a detached [DIS Detached Signature Provenance](StructureDefinition-DIS-SignatureProvenance.html) (`Provenance.signature` JWS).

The `DocumentReference` SHALL carry one `content[0].attachment` with `contentType` set to `application/ld+json`, `content[0].format` set to `dis-odrl-format#data-request-authorization`, and the complete issued [DIS ODRL Agreement](odrl-content.html#odrl-authorization) in `data` as Base64-encoded UTF-8 JSON-LD. The attachment SHALL omit `url`. The embedded ODRL JSON-LD Agreement is the single source of truth; DIS does not mirror ODRL permissions, validity windows, or purposes into parallel FHIR structural fields. The publisher SHALL protect the `DocumentReference`, its narrative, and its search results under the authorization governing discovery of the embedded Agreement. See [FHIR R4 DocumentReference]({{site.data.fhir.path}}documentreference.html).

| `DocumentReference` element | Cardinality | Source and interpretation |
| --- | --- | --- |
| `id`, `meta.versionId` | 1..1 each | Identify the exact resource revision in a version-specific HTTPS FHIR reference (`/DocumentReference/{id}/_history/{vid}`). |
| `masterIdentifier` | 1..1 | Agreement revision `uid`, with `system = urn:ietf:rfc:3986`. |
| `identifier` | 0..* | Optional upstream correlation identifiers (`system = urn:ietf:rfc:3986`), such as an external dataspace `agreementId` or `dis:sourcePermit` IRI. |
| `status` | 1..1 | Document lifecycle status (`current`, `superseded`, `entered-in-error`). Current grant effectiveness is still verified independently against a trusted status source. |
| `type` | 1..1 | Fixed to `dis-document-type#data-request-authorization`. |
| `author` | 1..1 | The common Agreement assigner as an Organization reference. Use the assigner IRI (for example, an HTTPS URI, W3C `did:`, or `spiffe:` IRI) in `Reference.identifier.value` with `system = urn:ietf:rfc:3986`. A literal Organization reference may also be supplied when it identifies the same organization. |
| `description` | 1..1 | Human-readable title or summary supplied by the publisher. |
| `date` | 0..1 | Issuance timestamp when supplied by the issuing authority. |
| `content.attachment` | 1..1 | Inline Base64-encoded UTF-8 JSON-LD (`contentType = application/ld+json`, `url` omitted) containing the complete DIS ODRL Agreement. |
| `content.format` | 1..1 | Fixed to `dis-odrl-format#data-request-authorization` from the [DIS ODRL Format CodeSystem](CodeSystem-dis-odrl-format.html). |
| `relatesTo` | 0..* | Optional provenance linkage to superseded or replaced authorization revisions. |
{: .grid}

The Manager SHALL verify that `DocumentReference.masterIdentifier.value` matches the embedded Agreement's `uid` and that `DocumentReference.author.identifier.value` matches the Agreement's assigner IRI. The Manager SHALL use the embedded ODRL Agreement to evaluate the job's authorization. The `DocumentReference` narrative or a client display MAY summarize the approved scope and conditions for authorized readers.

FHIR R4 defines [DocumentReference search parameters]({{site.data.fhir.path}}documentreference.html#search) including `identifier`, `author`, `date`, `type`, `format`, and `status`. If the server indexes the logical Organization identifier for `author`, declare the supported search behavior.

See the [UC-2 Authorization example](DocumentReference-grouped-fhir-authorization.html), the [readable Agreement](examples-odrl.html#decoded-authorization-example), and the [authorization verification checks](testplan.html#authorization-contract-validation).

<div id="grant-validation-and-scope"> </div>

## 3:PXX.1.2 Grant Validation and Approved Scope

Before acceptance or synchronous processing the Manager SHALL establish that the grant is currently effective. The Manager SHALL use a trusted status source for the exact Agreement revision. The method for obtaining status is deployment-defined. The Manager SHALL establish current effectiveness independently of the historical `DocumentReference` and its `status`. If status cannot be established, or if the grant is expired, revoked or superseded, the Manager SHALL deny the job. The Manager SHALL check current authorization again before releasing the result, evidence or download access, including on retries and asynchronous retrieval.

For each payload set, the Manager SHALL validate the selected permission against the authenticated Requester or authorized delegate, the purpose of the submission, the declared binding and release, the selected policy canonical and version, and the approved data scope. The Manager SHALL establish coverage for the exact manifest and versions of its inputs, either by verifying the selection against authoritative scope criteria or by verifying trusted preparation evidence that binds the Agreement revision, permission, manifest and input versions. The methods of evaluating source-specific criteria and conveying preparation evidence depend on the deployment. The Manager SHALL deny processing if coverage cannot be established. The grant SHALL NOT be inferred from service credentials or from the selected transformation policy. An optional [purpose classification](odrl-content.html#purpose-classification) records the issuer’s ISO/TS 14265:2024 classification. The Manager SHALL evaluate the specific approved purpose IRI in the Agreement.

<div id="job-result-recipient"> </div>
<div id="result-recipient-eligibility"> </div>

## 3:PXX.1.3 Result Recipient Eligibility and Release

Before accepting an asynchronous job or beginning synchronous processing, the Manager SHALL establish that all selected permissions use the same recipient organization IRI and that the chosen processing mode provides an eligible caller for the complete result.

- **Synchronous job.** The authenticated submitting caller SHALL be authorized to receive the complete result on behalf of the recipient organization.
- **Asynchronous job.** The Manager SHALL establish that the original Requester or an explicitly authorized retrieval delegate is authorized to receive the complete result on behalf of the recipient organization. The Manager uses deployment-defined trusted information to establish the caller's authority and any delegation. Agreement recipient status alone grants no access to the job.

If either admission check fails, the Manager SHALL return HTTP 403 with an R4 `OperationOutcome` before accepting the job or dispatching work. Each admitted job has one release audience across all of its sets.

Before returning or enabling access to a result, the Manager SHALL verify that the grant is still effective and that the actual caller remains entitled to receive every set on behalf of that recipient organization. Apply this check to synchronous responses, recovery and replay of synchronous results, and asynchronous retrieval. The Manager SHALL enforce all applicable destination restrictions on direct and referenced access. When a result service controls retrieval, the Manager SHALL ensure that the service enforces those restrictions and current release authorization. If the caller fails a release check, withhold every set, its evidence and download access from that caller.
