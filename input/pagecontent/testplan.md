## DIS Conformance Test Plan

This draft checklist follows [Volume 1](volume-1.html), the authoritative profile baseline. Detailed procedures, fixtures and expected messages remain drafting work. This page does not report executed interoperability tests.

## Actor and Transaction Conformance

### Actor and Option Coverage

- De-Identification Requester: ITI-x1; ITI-x4 when DIS-ASYNC-JOB is declared.
- De-ID Manager: ITI-x1 and ITI-x3; ITI-x4 for DIS-ASYNC-JOB and ITI-x7 for DIS-ASYNC-TASK.
- De-Identifier: ITI-x3; ITI-x7 when DIS-ASYNC-TASK is declared.
- Integrated De-ID Manager/De-Identifier: content conformance in standalone mode; ITI-x1 when external job submission is supported, and ITI-x4 when DIS-ASYNC-JOB is declared. ITI-x3 and ITI-x7 do not apply.

Check the mandatory R4 protocol binding on external transactions, the applicable content requirements and the required actor groupings against Volume 1. Check DIS-FHIR-Payload support for each actor and at least one declared reversibility option for each processing actor. Test async job and task options independently and reject unsupported capability combinations before dispatch.

### Wire and Release Procedures

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Requester, Manager, and De-Identifier with R4 list delivery | Authorize and submit only the [UC-2 R4 payload set](examples-grouped-fhir-job.html#grouped-fhir-submission). Omit `Prefer: respond-async` on both submissions. Repeat with no `payload-set` input, a duplicated `setId`, an unexpected Task input code, and a Parameters body. Send an ITI-x3 task submission with its execution plan input missing. | The valid exchange returns HTTP 200 and one result with matching set ID, evidence and valid status. Each invalid submission returns 400 without acceptance, dispatch or a result. |
| Manager with both async options; peers with the option used on their leg | Inspect the [async capability declarations](volume-2.html#asynchronous-capability-declaration) on the corresponding client and server operation entries. Run all supported synchronous and asynchronous combinations with the same policy and data and a fresh submission identifier per run. Poll accepted work while pending and after completion. Compare with a server that declares only synchronous processing. | Only the selected legs return 202 with a polling URL associated with the submitted `Task.identifier`. Pending responses carry no result. Successful polls return the same Parameters shape as synchronous success. The initiator selects async only when the corresponding server entry declares it. |
| Manager and De-Identifier with FHIR payload support | For each supported manifest format, match the full capability entry and dispatch a task. In a separate run, return an otherwise valid task result in the other manifest format. | The successful task result uses the assigned input manifest format. A mismatched result fails validation and the Manager withholds all job output. |
| Worker serving an asynchronous reversible task | Poll the same URL as the assigned Manager, then as a different authenticated Manager without task access. | The assigned Manager can retrieve the authorized result. The other Manager receives an authorization error without task state, evidence, or mapping. |
| Manager and worker after an accepted job | Return a transient ITI-x7 error, then return successful task output on a subsequent authorized poll. Repeat with a terminal task failure after another set has completed. | The transient error leaves the task unresolved. In the success run, the Manager can complete the job after validation. In the failure run, ITI-x4 returns 422 with an OperationOutcome and the Requester cannot retrieve either result set. |
| Manager processing an asynchronous job with synchronous worker dispatch | Accept the job with HTTP 202, then have the synchronous ITI-x3 assignment fail. Repeat with a definitive rejection of an async assignment. | The Requester receives the terminal failure on an authorized ITI-x4 poll. No result is released. |
| Worker receiving an asynchronous assignment | Submit a malformed Task, submit with invalid credentials, and repeat with an unsupported payload version or asynchronous mode. In a separate valid run, make a referenced payload unavailable after acceptance. | The admission failures return 400, 401, or 422, respectively, without a handle. The accepted run returns HTTP 202 with a task handle and reports the later failure through ITI-x7. |
| Job or task responder with documented terminal retention | Poll an accepted item while pending and again after it reaches a terminal state, within the responder's documented retention period. Test an expired handle separately. | The authorized caller can retrieve the status during the documented period. An expired handle reports a retrieval error. |
| Manager with a two-stage policy | First pseudonymize a Patient, then apply a record-level transformation. Repeat with two ruleSets in the same stage selecting that Patient. | The later operation receives the validated preceding output. The Manager preserves policy order and returns one authoritative result. A plan with unresolved output composition is rejected before dispatch. |
{: .grid}

### Work Order Identifier and Recovery

Exercise the [shared identifier and retry rules](volume-2.html#submission-retries) on ITI-x1 and ITI-x3.

| Stimulus | Pass criteria |
|---|---|
| Send equivalent submissions concurrently, then repeat once the original response is available. | Only one work item starts. A pending retry returns HTTP 409 with `DIS-Submission: pending`. A later retry replays the recorded response and, for async acceptance, the original polling URL. |
| Reuse the scoped identifier with a changed body or processing selection. | HTTP 409 with an OperationOutcome indicating an identifier conflict. The original work item is preserved. |
| Lose either submission response and recover with refreshed credentials for the same actor. Repeat for a never-submitted identifier and from another actor. | An accepted submission returns the original URL with `DIS-Submission: replayed`. Recovery for an absent record starts no work. The other actor learns nothing about the original submission. |
| Lose an asynchronous ITI-x3 submission response while the Manager is cancelling the job. Repeat with an accepted assignment, a recorded rejection and an absent record. | The Manager cancels an outstanding assignment once it recovers its URL, accounts for a recorded rejection without starting work, and treats an absent record as unresolved. No recovery creates an assignment or permits result release. |
{: .grid}

<a name="job-and-execution-task-correlation"></a>

### Correlating De-Identification Jobs and Tasks

Exercise the [assignment correlation and disclosure rules](volume-2.html#assignment-correlation).

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Manager with two accepted jobs and multiple assignments | Use two Requesters with the same submitted `Task.identifier` pair and reuse the same `setId`, ruleSet ID, and stage ID in both jobs. Dispatch to the same De-Identifier and deliver results out of order. Where cancellation is supported, cancel one job while both have outstanding work. | Each result, audit record, and cancellation action is associated with the correct job and assignment. The other job's processing and result remain independent. |
| Manager and De-Identifier with an authorized parent alias | Run once with disclosure denied and once with disclosure authorized. Compare the assignment without `Task.partOf` and the assignment with an authorized identifier-only `Task.partOf`. Repeat with a literal parent URL, a missing identifier system or value, `Task.basedOn`, or `Task.groupIdentifier`. | Both valid forms are accepted. Invalid forms are rejected before task admission. The valid request discloses only the authorized assignment and any permitted opaque parent alias, and that alias conveys no job access. |
{: .grid}

### Asynchronous Job and Task Cancellation

Use the [cancellation contract](volume-2.html#asynchronous-cancellation) with synthetic data. Verify that the asynchronous processing support extension on each applicable submission operation declares both polling and cancellation.

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Requester and Manager declaring DIS-ASYNC-JOB, and the Manager and both De-Identifiers declaring DIS-ASYNC-TASK | Adapt the [two-file cohort](examples-bulk-fhir-cohort.html) to use two authorized sets. Submit the job and both tasks with `Prefer: respond-async`. Send DELETE to the job URL while one task runs and the other acceptance is in flight. | The job and both tasks return HTTP 202 with their respective polling URLs. The Manager returns pending cancellation, stops new dispatch, and sends DELETE to each outstanding task URL as it becomes available. Once both tasks reach known terminal states, the job poll returns HTTP 410 with `DIS-Cancellation: cancelled`. No job output is released. |
| Requester and Manager with a synchronous worker as in [UC-2](examples-grouped-fhir-job.html) | In separate runs, send DELETE before dispatch, while the original synchronous submission is still in flight, and after the worker is known terminal while the job is still active. Exercise both orderings of dispatch and cancellation at the dispatch boundary. | Before dispatch or after the worker is known terminal, the Manager accepts cancellation of the active job, withholds results, and dispatches no further task. While the original submission is still in flight, cancellation returns HTTP 409 and ordinary job processing continues. The Manager resolves each ordering at the dispatch boundary without starting a synchronous assignment after accepting cancellation. |
| Manager and De-Identifier declaring DIS-ASYNC-TASK | Submit a task with `Prefer: respond-async`. After HTTP 202, send an authorized DELETE to the task URL while the task is active. | ITI-x7 accepts cancellation and confirms it after the task stops. Subsequent polls report cancellation and withhold the task result. |
| Obsolete submission opt-in | Send `DIS-Cancellation: required` on ITI-x1 or ITI-x3, with and without `Prefer: respond-async`. | Each returns HTTP 400 with an R4 OperationOutcome without accepting the submission. |
| Receiver with authorized polling and cancellation callers | Repeat an authorized DELETE while pending and after confirmation. Also send DELETE without an IUA token and with a token that passes ITI-72 for the cancellation request while the caller lacks DIS cancellation authority. | The authorized retry returns the recorded outcome without creating work. The other requests return 401 and 403 respectively, without disclosing cancellation details or altering state. |
| Manager and De-Identifier in a completion race | Complete one task just before the Manager cancels it. In a separate run, make the job result available just before the Requester requests cancellation. | The task's DELETE returns HTTP 409 and the ordinary poll confirms terminal completion. The Manager discards the task output when job cancellation was accepted. In the second run, the job's DELETE returns HTTP 409 and ordinary authorized retrieval remains available. |
| Manager with an unresolved remote assignment | Drop the task submission response or make the task endpoint unavailable during cancellation. Continue authorized job polling beyond the advertised confirmation interval. | The Manager uses recovery-only requests for a lost handle and starts no new assignment. While confirmation is pending, job polling returns HTTP 202 with `DIS-Cancellation: pending`. If work remains unconfirmed when the interval expires, polling returns HTTP 422 with `DIS-Cancellation: unconfirmed`. No result is released. |
| Cancellation receiver with a retained unconfirmed outcome | For ITI-x4 and ITI-x7, establish that the outstanding work stopped after reporting `unconfirmed` but before the polling URL expires. Poll and repeat DELETE with authorized credentials. | The poll returns HTTP 410 and DELETE returns HTTP 204, both with `DIS-Cancellation: cancelled`. The confirmed outcome remains available for at least the documented cancellation retention period from confirmation. No result is released. |
| Externally invoked Integrated actor declaring DIS-ASYNC-JOB | Submit and cancel an accepted job while local processing is still running. | The actor stops processing, reports confirmation after local work stops, and withholds the result. All exchanges use ITI-x1 and ITI-x4. |
{: .grid}

### Cancellation After a Lost Synchronous Task Response

Use an accepted asynchronous job, a synchronous ITI-x3 assignment and authorized job cancellation and recovery. End the original ITI-x3 exchange without delivering its response. Keep the job active so the Requester can send an authorized DELETE to the job URL. Make this assignment the only one that must be resolved for cancellation to be confirmed. Apply the [synchronous task recovery](volume-2.html#synchronous-task-recovery) and [job cancellation](volume-2.html#job-cancellation) rules.

| Case | Procedure | Pass criteria |
|---|---|---|
| Lost successful response | Complete the synchronous assignment successfully. Drop its response, then request cancellation and allow recovery of the retained result. | Recovery returns the original HTTP 200 response with `DIS-Submission: replayed` and `DIS-Task-Outcome: completed`. The Manager accounts for terminal completion, discards the recovered result and confirms cancellation without releasing output, evidence or mappings. |
| Lost execution failure | Start execution and record a failure. Drop the response, then request cancellation and allow recovery. | Recovery replays the error status and R4 OperationOutcome with `DIS-Task-Outcome: failed`. The Manager accounts for terminal failure and confirms cancellation. |
| Lost admission rejection | Record a definitive rejection before execution. Drop the response, then request cancellation and allow recovery. | Recovery replays the rejection with `DIS-Task-Outcome: rejected`. The Manager accounts for a task that did not start and confirms cancellation. |
| Unresolved after the confirmation interval | In separate runs return HTTP 409 with `DIS-Submission: pending`, HTTP 404, HTTP 410, or a replay with a missing, unknown, repeated or inconsistent `DIS-Task-Outcome`. Keep the assignment unresolved beyond the confirmation interval. | The Manager stops dispatch and withholds results on accepting job cancellation. It leaves cancellation pending until the interval expires, then reports HTTP 422 with `DIS-Cancellation: unconfirmed`. It creates no replacement assignment. If a valid terminal response is recovered while the job polling URL remains available, cancellation becomes confirmed. |
| Recovery denied | Repeat recovery as an unauthorized actor or revoke the Manager’s authority to make the recovery request. | The De-Identifier omits the replay classification and discloses no task output or state. The Manager treats a recovery denial as unresolved. |
{: .grid}

### Transport, Authorization and Audit

Apply the [actor grouping table](volume-1.html#required-groupings) and the [shared transaction authorization and audit rules](volume-2.html#transaction-authorization) to the actors and options under test. Use synthetic work items and credentials.

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Actors on either DIS exchange | Inspect each actor's declared ATNA grouping. Connect over TLS 1.2 or later with both trusted peers, then repeat with an untrusted peer. | The Requester declares Secure Application. Each processing actor declares Secure Node or Secure Application. Only the trusted peers can complete the DIS exchange. |
| Requester, retrieval delegate, and job responder | Poll with a delegate credential that permits retrieval only. With that credential, attempt job cancellation and recovery of the original submission. Repeat recovery as the original actor using renewed credentials. | The delegate can poll within its authorized scope. Its cancellation and recovery attempts reveal no protected state and cause no change. Authorized recovery under the original actor identity returns the retained submission outcome. |
| De-Identifier and two authenticated Managers | Give one Manager a task assignment. Have the other Manager attempt recovery, polling, and cancellation using the known identifier or polling URL. | The assigned Manager can perform its authorized actions. The other Manager obtains no task state, output, evidence, or generated mapping, and its attempts leave the assignment unchanged. |
| Polling initiator with a configured trusted responder | Return a polling URL for an unauthorized endpoint. Repeat with a trusted initial URL that redirects to an unauthorized destination. | The initiator sends no poll, cancellation request, or credentials to the unauthorized destination. |
| Manager and result service after completion | Revoke the Requester's release authorization before it retrieves the job result. Attempt an authorized submission replay for a completed synchronous job after its release authorization has been revoked. | The responder and result service withhold the output and evidence. A replay does not bypass the current release check. |
| Audit inspection on both actor exchanges | Exercise initial submission, recovery, authorized and denied polling, terminal failure, and allowed and denied cancellation where supported. For dataspace-governed jobs, include an upstream `agreementId` and transfer identifier. | The audit trail records the actions and outcomes required by each transaction. Where BALP structured logging is used, job records conform to [DIS Job Transaction AuditEvent](StructureDefinition-DIS-JobAuditEvent.html) (correlating `auditCorrelation` to `DIS-Evidence` and preserving `dataspaceAgreement`/`dataspaceTransfer` when present) and task records conform to [DIS Task Transaction AuditEvent](StructureDefinition-DIS-TaskAuditEvent.html) (recording `ruleSetId`, optional `stageId`, `payloadBinding`, and `payloadVersion` without job-level authorization or dataspace agreements). Logs and error diagnostics omit tokens, signed access URLs, source payload bodies, salts, and lookup contents. |
{: .grid}

### IUA authorization on external exchanges

Use the [DIS actor grouping table](volume-1.html#required-groupings) and [shared authorization denial rules](volume-2.html#transaction-authorization).

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Requester, distributed Manager, De-Identifier and externally invoked Integrated actor | Inspect the IUA roles and server CapabilityStatements. Exercise the applicable job and task submission, recovery, polling and cancellation paths. | Each initiator sends a token for its responder. The Manager acts as the job Resource Server and the task Authorization Client. Each DIS server REST entry advertises IUA. A standalone Integrated content claim has no DIS IUA exchange. |
| Job and task responders with ITI-72 enabled | Repeat each supported exchange with a missing token, an expired token, a token for another audience where an audience claim is used, and a token whose scope or IUA access policy denies the request. | The responder returns HTTP 401 with an R4 OperationOutcome and withholds work item state, output, evidence and mappings. No work item changes state. |
| Job and task responders after a successful ITI-72 check | Use a token that passes ITI-72 and a caller who lacks the separate DIS permission for the requested action. Exercise a denied job grant, recovery denied to the original submitter, a denied poll, and a caller who can poll but lacks DIS cancellation authority. | The responder returns HTTP 403 with an R4 OperationOutcome without exposing or changing work item state. A denied action does not report a processing failure. |

### Policy Admission and Execution

Use a profiled Agreement with two permissions selecting distinct sets and exact policy revisions. Confirm that the Manager checks the Agreement before synchronous processing or asynchronous acceptance. Repeat with a malformed or non-versioned authorization reference, a missing permission, an untrusted issuer, a different purpose or policy revision, a substituted input version, and an unrecognized required operand. Expect HTTP 400 for malformed inputs and HTTP 403 for a well-formed grant whose conditions the Manager cannot establish. Verify that none of these failures dispatches a task. Revoke the grant after acceptance or attempt retrieval from an unapproved recipient identity or result destination, and verify that the Manager withholds results, evidence and download access.

<a name="authorization-contract-validation"> </a>

#### Result Recipient Eligibility

Use a single Agreement with two selected permissions and distinct payload sets. Apply the [recipient eligibility rules](volume-3-authorization.html#job-result-recipient) to the original Requester and any retrieval delegate. Use a fresh job identifier for each submission.

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| Requester and Manager with one recipient organization across both sets | Submit a synchronous job as a caller authorized to receive both sets. Repeat as a caller authorized to submit but ineligible to receive them. | The first caller receives the complete validated result. The second receives HTTP 403 and an R4 OperationOutcome before processing or dispatch. |
| Requester submits for another recipient organization | Submit an asynchronous job with an explicit retrieval delegate authorized to receive both sets for that organization. After processing completes, poll as the delegate and as the original Requester who can poll but lacks release authority. | The eligible delegate receives both sets. The original Requester receives HTTP 403 and an R4 OperationOutcome without output, evidence or download access. |
| Requester submits for another organization with no eligible retrieval delegate | Submit the same asynchronous job with permission to submit but no caller eligible for the complete result. | The Manager returns HTTP 403 with an R4 OperationOutcome before HTTP 202 or task dispatch. |
| Agreement names different recipient organizations for the two selected permissions | Submit the two sets together in both processing modes. | The Manager returns HTTP 403 with an R4 OperationOutcome before processing or dispatch. Neither organization receives a partial result for that job. |
| Delegate becomes ineligible after asynchronous admission | Revoke the delegate's result authority while preserving poll access. Poll after completion. Repeat with a synchronous result replay after the submitting caller has lost release authority while retaining permission to recover the submission. | Both exchanges withhold every set, evidence and download access. A poll denial leaves the recorded processing outcome intact. |

#### Authorization Document Validation

| Actor and stimulus | Pass criteria |
|---|---|
| Inspect the Requester's [UC-2 job](Task-grouped-fhir-job-request.html) and resolve its version-specific [DocumentReference](DocumentReference-grouped-fhir-authorization.html). | The `DocumentReference` id and version match the reference. The single content attachment contains inline Base64 data with content type `application/ld+json`, format `dis-odrl-format#data-request-authorization`, and no URL. The decoded Agreement identifies both selected permissions and binds each set to its approved policy version. |
| Submit a job with an unversioned `DocumentReference` reference or a `Contract` as the authorization input. Repeat with an attachment that contains malformed JSON-LD or a URL in place of inline data. | The Manager returns HTTP 400 and does not accept the job or dispatch a task. |
| Submit a job referencing a `DocumentReference` whose `masterIdentifier` differs from the embedded Agreement's `uid`. | The Manager returns HTTP 400 and does not accept the job or dispatch a task. |
| Submit a job with an optional `Task.input[authorization].valueReference.identifier` (`urn:ietf:rfc:3986`) carrying the Agreement `uid` or opaque upstream dataspace `agreementId`. | The Manager accepts the job, evaluates the embedded ODRL Agreement as the single source of truth, and correlates the identifier in BALP audit records. |
| Return a different resource id or version when the Manager resolves the reference. Repeat with a matching `DocumentReference` for which the Manager cannot establish current Agreement status. | The Manager returns HTTP 403 and does not accept the job or dispatch a task. |
| Submit or attempt result retrieval at the Agreement's exclusive upper time bound. | The Manager denies submission or result release, respectively. |
| On a server that declares support for searching by Agreement identifier, search for the issued `DocumentReference` using that identifier. | The server returns the authorized `DocumentReference` revision where the identifier matches. |

#### Purpose Classification

| Stimulus | Pass criteria |
|---|---|
| Submit the same authorized purpose in jobs that refer to individually issued Agreements with the [purpose classification](odrl-content.html#purpose-classification) omitted, present with one code, and present with several distinct codes. Exercise a heading code, `D4`, `7.1`, and `7.2`. | Classification is optional. Each valid code is accepted without changing the authorization decision. |
| Use a different specific purpose IRI that the issuer classifies under the same ISO code as the approved purpose. Repeat with `7.1` and `7.2`. | The Manager returns HTTP 403 and does not accept the job or dispatch a task. |
| Repeat with a malformed classification in a referenced Agreement. Use an unsupported edition or system, an unknown code, a numeric code, duplicate codes, and an empty array. | The Manager returns HTTP 400 and does not accept the job or dispatch a task. |

#### Policy and Plan Validation

Configure the Requester with access to the approved policy and the Manager with a trusted means of obtaining or verifying the same version. Test both Requester-carried (`Task.contained` `DISPolicy` + optional `DISSignatureProvenance`) and Manager-resolved Policy `DocumentReference` resources. Verify authorization consistency, integrity, content conformance and currency before acceptance or dispatch.

| Stimulus | Pass criteria |
|---|---|
| Submit the authorized canonical URL and version with the approved Policy `DocumentReference`. Repeat with the Manager resolving the same approved version. | Both modes use the exact approved rules. The Requester can read the same approved version in both cases. |
| Substitute a different valid policy or version for one payload set. | The Manager returns an authorization consistency error with no acceptance, dispatch or result. |
| Submit a job with two sets under different approved policies. Give both policies the same reversibility mode, then repeat with one policy declaring the other mode and approval for that policy. | With a common mode, every ITI-x3 task submission carries that mode. With mixed modes, ITI-x1 returns HTTP 422 with an OperationOutcome before acceptance or dispatch and returns no result. |
| Modify the carried rules while retaining their declared URL and version. Repeat with Manager-resolved content that changes under the same identity. | The Manager returns an integrity error with no acceptance, dispatch or result. |

Exchange a compiled ODRL Set in the R4 Execution Plan `DocumentReference`. Verify that `DocumentReference.type` carries `dis-execution-plan` from the [DIS Document Type CodeSystem](CodeSystem-dis-document-type.html) and `content.format` carries `dis-execution-plan` from the [DIS ODRL Format CodeSystem](CodeSystem-dis-odrl-format.html). In separate runs, omit the type or substitute another code or system and verify that the De-Identifier rejects the plan before processing. Reverse the serialized obligation array while preserving the explicit rule order and verify identical outputs. Change the rule-order list to reference an absent or repeated obligation, substitute the payload-set or stage ID, and repeat with an invalid FHIRPath selector, an unknown action parameter or an unsupported context. Verify that the De-Identifier returns HTTP 400 without accepting the task, performing transformations, or returning a result.

Check the [ODRL action parameter binding](odrl-content.html#action-parameters) in both policy admission and plan validation.

| Stimulus | Pass criteria |
|---|---|
| Submit a policy with one valid refinement per required operand. Repeat with a missing or duplicate operand, an operator other than `eq`, a numeric value encoded as a string, an out-of-range value, and a refinement on `dis:remove`. | The Manager accepts the valid policy and rejects each invalid policy before dispatch. A task with the same invalid parameter syntax receives HTTP 400 before processing. |
| Compare fixed replacement and lookup-backed replacement. Repeat with both `dis:value` and `dis:source` in one action and with a lookup-backed assignment missing the required table. | The two valid forms use their selected replacement source. The conflicting or incomplete requests yield no successful result. |
| Compile a salted hash rule under a job-level scope, then compile an unsalted rule for a permitted target. Repeat with an unresolved scope in a salted plan, a scope in an unsalted plan, and missing `dis:pseudonymSystem` for an Identifier target. | The first plan carries its exact resolved scope and the second omits the scope refinement. The De-Identifier rejects each invalid plan before processing. |
| Compile a date-shift policy without `dis:scope` using its authorized policy linkage scope and a compatible derivation capability. Repeat without an explicit or policy scope. | The first assignment uses the resolved scope and preserves the approved offset bound. The Manager rejects the second policy before dispatch. |

Cover DPV–ODRL compilation and packaging, ordered rules, one execution plan per ruleSet, and optional stage ordering. Full composable execution plans and dataset-level statistical disclosure control are outside the scope of this supplement.

Compile separate patient `pd:BirthDate` and `pd:Name` targets for an R4 Patient with both elements. Verify that each applicable selector governs only its declared category, and that first-match order is preserved. Repeat with an unmapped role or location and verify rejection before dispatch.

#### Deployment signature and disclosure settings

Use the [UC-4 verification example](examples-cloud-decision-support.html#signature-verification) with detached `DIS-SignatureProvenance` policy signatures required. Verify successful admission with the original signed policy in both delivery modes (inline `policyContent` + `policySignature` in `Task.contained`, and Manager-resolved). Repeat with the detached signature absent, an altered `DocumentReference` version or ODRL attachment, a mismatched `Provenance.target`, and an untrusted signer. Each case SHALL fail admission without dispatch. Repeat with an unsigned policy and signatures not required. The Manager still checks the exact approved content and current authorization. When the deployment requires authorization or execution-plan signatures, exercise missing and invalid detached signatures before job or task acceptance, respectively.

Run successful synchronous and asynchronous cases with supporting document disclosure enabled and disabled. Verify that a permitted supporting authorization or policy document is separate from the selected clinical payload. In a deployment that requires a supporting document and withholds results when access is denied, verify that an ineligible recipient receives neither the restricted document nor the result.

#### Source Policy Identity in an ITI-x3 Plan

Use the [source policy identity rules](volume-3-execution-plan.html#execution-plan-source-policy). Dispatch the [UC-2 R4 clinical task](Task-grouped-fhir-task-patient-r4.html) using the execution plan and approved Policy `DocumentReference` from the [hosted artifact collection](Bundle-grouped-fhir-hosted-artifacts.html). Give the De-Identifier access to the plan and assigned payload. Keep the source Policy `DocumentReference` inaccessible to the De-Identifier.

| Actor | Stimulus | Pass criteria |
|---|---|---|
| De-Identifier | Execute the original task. Decode the result's `payloadResult.resultPackage` and inspect its DIS Evidence Provenance. | `Provenance.policy` equals the single `DocumentReference.relatesTo.target.reference` (`code = transforms`) to the Policy `DocumentReference`'s `/_history/1` revision. The De-Identifier completes without retrieving the source Policy `DocumentReference`. |
| De-Identifier | In separate submissions, omit `relatesTo`, omit the literal reference value, use an unversioned `DocumentReference` URL, use a versioned `Contract` or `Library` URL, or supply two source policy references. | The De-Identifier returns HTTP 400 and an R4 `OperationOutcome` before transformation. It returns no result. |
| Manager | During plan assembly, substitute a syntactically valid Policy `DocumentReference` reference for a different revision from the one approved for the set. | The Manager detects the mismatch and does not dispatch the plan. |
{: .grid}

### Shared Policy Across Payload Sets

Submit one ITI-x1 job with separate R4 and R5 Encounter sets. Include a verified Patient in each set and give each Encounter its release-specific period element. Use the same approved DPV–ODRL policy for both sets. It removes the patient's structured `pd:MedicalHealth` data. Use compatible De-Identifiers and request asynchronous processing when both job actors support it.

| Case | Setup or change | Pass criteria |
|---|---|---|
| Both sets approved and supported | Approve the shared policy for both sets. Verify the Patients in both assignments. | Each plan declares the mapping revision for its payload release, and selects the assigned Encounter's `period` in R4 and `actualPeriod` in R5. Each result carries the correct set ID and evidence. |
| Approval applies to only one set | Keep both sets within the authorized data scope and approve the policy for the R4 set only. | ITI-x1 returns an error before acceptance or dispatch. No result is released. |
| Mapping or subject coverage fails | Restore approval for both sets. Test with the R5 mapping unavailable, then use an unresolved Encounter subject in the R5 assignment. | The Manager fails compilation before dispatch and withholds both sets. |
| Wrong mapping on task | Submit an otherwise valid R5 task and plan carrying the R4 mapping IRI, then exchange the releases. | The De-Identifier rejects both mismatched plans before processing. |
{: .grid}

### Processing Capability Declarations

| Actor and setup | Stimulus | Pass criteria |
|---|---|---|
| De-Identifier or Integrated actor | Inspect the [capability declarations](volume-3-fhir-addressing.html#fhir-processing-capabilities) against the [De-Identifier CapabilityStatement example](CapabilityStatement-example-async-de-identifier.html). | Each reversibility option is declared independently of the entries for release, manifest formats and actions. The processing entries together advertise all nine core actions. Actors claiming the reversible option support the required mapping mechanisms. |
| Manager choosing between De-Identifiers with identical R4 action entries, one declaring only `irreversible` and the other declaring both modes | Submit a reversible assignment using supported `hash` parameters with Manager-managed mappings. Repeat with an irreversible assignment using supported `hash` parameters. Submit the reversible assignment directly to the irreversible-only De-Identifier. | Only the actor with reversible support is eligible for the reversible assignment. Either actor is eligible for the irreversible assignment. The irreversible-only De-Identifier rejects the direct reversible submission with HTTP 422 before processing. |
| Manager assigning an AES-FF1 rule to a De-Identifier declaring both modes | Check the advertised `encrypt` action and configuration revision. Try an authorized reversible assignment with the supported revision, then a reversible assignment with an unlisted revision. | The Manager dispatches only the compatible assignment after checking key availability. The approved policy must select reversible mode to use AES-FF1. |
| Manager with several candidate processing combinations | Submit an assignment that requires actions split across entries with different supported formats or releases. Repeat with a single entry that supports the complete assignment. Send an unsupported assignment directly to the De-Identifier. | The Manager dispatches only the compatible assignment. The De-Identifier rejects the unsupported direct submission with HTTP 422 before processing. |
| Processing actor advertising `date-shift` | Inspect the documented derivation method and version, scope forms, patient identity inputs and offset limit. Try a compatible assignment and one outside the declared limit. For a policy that requires consistency across tasks, repeat with incompatible worker derivation inputs. | The Manager dispatches only when the declared and provisioned capabilities satisfy the policy. Compatible workers apply the same authorized shift where required. |

### Transformation Actions

Use the [Volume 3 action definitions](volume-3-policy.html#transformation-actions) and [ODRL action parameters](odrl-content.html#action-parameters). Use approved rules with otherwise valid synthetic resources for the declared payload release. Use one rule per run unless the case specifies multiple rules. For a successful case, inspect the selected elements in the returned payload and validate the output in that release. For a negative case, use a separate submission. The De-Identifier rejects or fails the task with an R4 `OperationOutcome` and returns no partial output. The Integrated actor uses its local success or failure indication and produces the same valid output or withholds export on failure.

| Action | Input and applied rule | Expected output | Negative case |
|---|---|---|---|
| `remove` | Target `Patient.name` on a Patient with a name. | `Patient.name` and all its children are absent. | Target required `Observation.status`. |
| `redact` | Target `Patient.text` containing a narrative with text and a link. | `text.status` is `empty`. The entire `text.div` is `<div xmlns="http://www.w3.org/1999/xhtml">Narrative redacted</div>`. | Target `Patient.name`, which is a `HumanName`. |
| `replace` | Target `Patient.name` with `value = Withheld` on a name with `family = Example`, `given = [Alex]`, and `use = official`. | `family = Withheld` and `given = [Withheld]`. `use` stays `official`. | Send an empty `value`. Exercise lookup-backed replacement separately under [Reversible Lookup Mapping](#reversible-lookup-mapping). |
| `hash` | Target a `Patient.name.family` value of `example` with `mode = unsalted` and `algorithm = SHA-256`. | The value is `7a5d5b43b1725c76debaedcb17ccfb99d6bd99299593c8b18eab0b4d0e4643b9`. | Apply `mode = unsalted` to `Patient.identifier` containing a patient business identifier. Exercise salted patient hashing against the [patient identifier vector](volume-3-policy.html#3pxx123-patient-identifier-pseudonymization). |
| `truncate-date` | Target `Patient.birthDate = 1985-03-15` with `precision = year`. Repeat with `precision = year-month`. | The resulting values are `1985` and `1985-03`, respectively. | Send `precision = day`. |
| `date-shift` | In one task, apply one rule to `Patient.birthDate = 1985-03-15` and a second to an Encounter for that Patient using `Encounter.period` in R4 or `Encounter.actualPeriod` in R5, with start `2026-01-10` and end `2026-01-12`. Use the same authorized scope and set `maxOffsetDays = 0`. In a separate run, use a deployment test vector that derives `+2` days with `maxOffsetDays = 3`. | With a zero limit all three dates stay unchanged. With the `+2` test vector the dates are `1985-03-17`, `2026-01-12`, and `2026-01-14`. The interval remains two days. | Repeat with `Patient.birthDate = 1985-03`, which has insufficient precision for date shifting. |
| `round` | Target `Observation.value.ofType(Quantity)` in three Observations with values `57`, `15`, and `-15`, a common UCUM unit, and `step = 10`. | The values are `60`, `20`, and `-20`, respectively. The unit stays unchanged. | Send `step = 0`. |
| `truncate` | Target `Patient.address.postalCode = 02139` with `length = 3`. | The postal code is the string `021`, including its leading zero. | Send `length = 0`. |
| `keep` | Target the full approved `Patient.identifier` instance in the [repeated-element case](#fhirpath-selectors-and-rule-overlap). | Every field of that identifier remains unchanged. The other occurrence is removed by the later rule. | Add a `dis:value` parameter to `keep`. |
{: .grid}

Use [Processing Capability Declarations](#processing-capability-declarations) and [Pseudonym Derivation and Policy Compatibility](#pseudonym-derivation-and-policy-compatibility) for scope and salt compatibility, derivation versions, rotation and collision handling. Test protected parameter return or reuse only when an explicit capability contract permits it. The nonzero date-shift vector uses the deployment’s supported derivation and does not require support for incoming offsets.

### FHIRPath Selectors and Rule Overlap

Use the [FHIRPath addressing requirements](volume-3-fhir-addressing.html#fhirpath-element-addressing) and [plan evaluation rules](volume-3-execution-plan.html#3pxx212-execution-plan-json-structure-and-rule-evaluation). In the input resources, give each Observation a valid `status` and `code`. Give the Patient two valid identifiers with distinct systems and values. Run the applicable cases against each supported FHIR payload release. A standalone Integrated actor compiles and executes the same cases locally.

| Case | Procedure | Pass criteria |
|---|---|---|
| Typed choice and empty match | Submit two Observations, one with `valueQuantity` of 72 kg and one with `valueString` of `unknown`. Apply `remove` to `Observation.value.ofType(Quantity)`. Repeat with the unqualified selector `Observation.value`. | The typed selector removes only the quantity. The string Observation succeeds unchanged. The unqualified selector removes both values. |
| Invalid selector target | Submit a task plan with `Observation.value[x]` as a selector. In a separate run, use `Patient.identifier.count()`. | The De-Identifier rejects the selector before processing in both runs. |
| First match on a repeated element | First apply `keep` to `Patient.identifier.where(system = 'https://example.org/approved-id')`, then apply `remove` to `Patient.identifier`. Give one of the two identifiers the approved system. | The full approved identifier remains unchanged. The other identifier is removed. |
| Conflicting ancestor and descendant actions | Apply `remove` to `Patient.identifier` and `keep` to `Patient.identifier.value` on the same Patient. Repeat with the two rules reversed. | The De-Identifier fails the task with an OperationOutcome and returns no partial output in either order. The Manager withholds job output. |
{: .grid}

### Payload, Evidence and Release

Cover R4 workflow resources with independently versioned R4 and R5 payloads. Verify declared-version validation and exercise inline R5 in an R4 wrapper and hosted R5 both directly and through a wrapper. Verify that a request for a payload release outside the supported binding is rejected before dispatch.

Submit one inline R4 Patient through a manifest package and verify that the List selects exactly the intended Patient. Verify that ITI-x3 carries the assigned set and that the returned result and evidence preserve its `setId`. Reject a Task with no `payload-set` input, a Task using a `processingTarget` or `resourceManifest` input code, a manifest with an unauthorized entry, and a payload whose release conflicts with the declared `payloadVersion`. Verify stable selection across retries and verify that task and job result manifests resolve to authorized de-identified resources. For bulk input, cover a complete authorized manifest, a dataset outside the approved scope, and missing files or expired access. Verify that a required input failure withholds all job output, including access through result endpoints.

Inspect all nine evidence elements: evidence identifier, outcome status, workflow reference, target identifier, policy-decision reference, ruleSet identifier, reversibility state, validation status and audit correlation identifier. Verify reference integrity and handling of narratives, extensions, contained resources and attachments.

Check Manager custody of mappings/reversibility records, mode-dependent retention, deletion of temporary mapping copies at task termination and exclusion of protected transformation material from recipient-facing output, evidence and logs. Patient association in UC-3/4 remains implementation-defined and outside standardized DIS transactions.

### Assigned Input Verification

Use authorized assignments, a trusted Manager and De-Identifier, and the [assigned input verification rules](volume-3-payload-bindings.html#assigned-input-verification). For negative cases, verify that the De-Identifier applies no transformation and the Manager releases no job output. Repeat hosted-content failures after asynchronous task acceptance and check that ITI-x7 reports the failure.

| Case | Procedure | Pass criteria |
|---|---|---|
| Inline package substitution | Verify and run the [preliminary stage assignment](Task-staged-async-preliminary-task.html) with its [decoded plan](DocumentReference-staged-async-preliminary-plan.html#decoded-odrl). Resubmit with a fresh task identifier and change the inline Patient bytes while preserving the set ID and referenced plan. | The original matches the plan source. The substituted package fails the digest comparison and the De-Identifier returns HTTP 400 with an R4 OperationOutcome before acceptance. |
| Hosted manifest identity | Run the [UC-2 R4 task](Task-grouped-fhir-task-patient-r4.html) using the expected immutable List and resource versions. For a new assignment, change the Task's manifest URL while keeping the plan fixed. | The original verifies and executes. The changed URL fails the plan source check before acceptance. |
| Hosted manifest or file substitution | Use the [bulk input digests](examples-odrl.html#hosted-input-digest-example) with the corresponding fixture bytes. In one run replace the manifest at its original URL. In another, replace one file at its original URL. Repeat the file case with its digest omitted and the host configured as a mutable source. | The original bytes pass. Changed bytes fail even when the URLs are unchanged. A mutable input without an expected digest fails verification. |
| Hosted immutable version mismatch | Use the UC-2 R4 version-specific URLs. Have the trusted test endpoint return a Patient with a different `meta.versionId` at its assigned URL. | The De-Identifier detects the version mismatch and fails the task before transformation. |
{: .grid}

### Bulk Result Content Identity and Access Renewal

Test the [bulk result content identity rules](volume-3-fhir-delivery.html#bulk-result-content-identity) with the [two-file R4 cohort example](examples-bulk-fhir-cohort.html). Record the validated output manifest and NDJSON bytes before release. Use an authorized Requester to retrieve the result. Compare the retrieved bytes after decoding any HTTP content coding. The test harness may use byte comparison or locally computed digests.

| Case | Procedure | Pass criteria |
|---|---|---|
| Substituted manifest | After validation and before release, attempt to replace the manifest at the same locator. Change `requiresAccessToken` and preserve both file URLs. | The result service refuses the replacement and serves the original validated manifest, or the producer detects the change and withholds the result. The Requester cannot retrieve the changed manifest as the released version. |
| Substituted file | Repeat with one valid NDJSON file changed at its original locator. Preserve the declared FHIR resource type and manifest. | The result service refuses the replacement and serves the original bytes, or the producer detects the change and withholds the result. The Requester cannot retrieve the changed bytes as the released version. |
| Authorized renewal | Where the deployment supports renewal, expire the temporary access for one file within the release window. Request renewal with authorized credentials, then repeat with a Requester lacking access. | Authorized renewal restores access to the original bytes and preserves the released manifest, file identities, and evidence coverage. Unauthorized renewal grants no access. |

For a signed-download deployment, repeat the renewal case with `requiresAccessToken = false`. The manifest lists a stable HTTPS capability URL for the selected file version. A request to that URL redirects to a short-lived signed download URL. Verify that the client follows the redirect without a SMART bearer token. After the signed URL expires, verify that the unchanged file URL listed in the manifest can yield a fresh signed link and that the expired link still fails. Compare the downloaded bytes with the validated version after HTTP decompression. Repeat with the capability removed or revoked and with the original file version unavailable. Neither case grants renewed access or returns a substitute version.

Exercise [bulk job result download authorization](volume-3-fhir-delivery.html#bulk-result-download-authorization) at the file service, including the final endpoint after a redirect.

| Case | Procedure | Pass criteria |
|---|---|---|
| Revocation before an issued link expires | Obtain a signed download URL and confirm it can retrieve the validated file while authorized. Revoke the grant or the recipient's release authority while the same link is still unexpired. Request the file through the manifest locator and directly from the final signed URL. Repeat with a byte-range request. | Both paths deny further output and renewal. The signed URL and any cached response grant no continued access. |
| Current authorization unavailable | With an unexpired signed URL from the successful run, make current release authorization unavailable to the service and request the file. | The service returns no file bytes. The retrieval denial does not turn the completed job into a processing failure. |
| Redirect outside the approved service boundary | Configure a permitted HTTPS result destination. First retrieve through a redirect within the boundary. Repeat with a redirect that leaves the approved boundary, including one that does so after an allowed intermediate hop. | The in-boundary path returns the validated file while authorized. The delivering service prevents the out-of-boundary redirect. If the retrieving actor is presented that redirect, it sends no request or credentials to the unapproved destination. |

For the substitution cases, repeat after release where the test setup allows the producer to detect a storage or retrieval fault. Confirm that the affected result set becomes inaccessible after detection and that access renewal does not expose substituted content. An authorization error or expired download does not by itself report a terminal job failure.

### Jobs with Multiple Payload Sets

Submit a job with two payload sets, distinct set identifiers, and an approved policy for each set. Verify dispatch and plan selection per set, including a handoff from bundled to hosted content that preserves the target set. Compare bundled and externally hosted manifest entries for each supported binding. For R5, exercise a direct hosted reference and R4 wrappers with inline bytes and with an HTTPS attachment URL. Reject an unqualified R5 reference that does not resolve to a conformant R4 wrapper, unresolved bundle-local references, wrappers with both data and URL, a mismatched payload release, duplicate set identifiers, inputs outside the applicable Task profile, and unauthorized manifest entries. Verify correlation of each result and its evidence to the submitted set. Fail one task after another set succeeds and verify that the Requester receives no output for either set.

### Result Packages and Evidence Coverage

Exercise fully inline R4 and wrapped R5 results, direct hosted R5 results, a List selecting bundled and hosted resources, and a bulk set with two NDJSON files. For each successful response, retrieve or decode its single `resultPackage`, validate the R4 Bundle, and verify that it has one manifest of the declared format and DIS Evidence Provenance. Verify that the outer result has no `manifest` or `evidence` part. Check synchronous task and job responses and the corresponding completed polling responses.

For a List, verify that evidence covers each selected resource or wrapper, including the exact revision and release extension for direct hosted R5. For bulk, match the file descriptors one to one to the JSON manifest, match evidence targets to those descriptors, and pass the extracted manifest to a Bulk Data client. Verify that hosted results remain accessible only to the authorized receiver. Apply the bulk content identity and renewal procedures above.

Repeat with missing evidence, the wrong manifest type, duplicate entry URLs, a missing or unlisted file descriptor, an unresolved target, a target outside the set, and an outer evidence part. Verify that the receiver rejects each result and that the Manager withholds release.

Inspect the actual attachments decoded or retrieved from the response. For a successful response, compare the returned `payloadResult.setId` values with the expected IDs from the original work order. An ITI-x3 or ITI-x7 result has exactly the assigned set. An ITI-x1 or ITI-x4 result has exactly one result per submitted set. Confirm the outer `validationStatus` parameter is `valid` and the DIS Evidence status codes are `complete` and `valid`. The Manager compares each task evidence `dis-ruleset` with the assigned ruleSet and each `Provenance.policy` with the policy reference in the dispatched plan.

| Receiver | Mutate one otherwise valid result per run | Pass criteria |
|---|---|---|
| Manager and Requester | Replace an expected `setId` with an unknown one. For a job response, also add an extra result and duplicate a known `setId` in separate runs. | The Manager withholds job output when a task result disagrees with the assignment. The Requester rejects a job result with any unknown, extra or repeated set. |
| Manager and Requester | Keep HTTP 200 and the original payload. Change outer `validationStatus` parameter to `invalid`. In separate runs change embedded DIS Evidence validation to `invalid` or its outcome to `error`. | The receiver rejects the inconsistent success result. The Manager withholds release when checking a task result. |
| Manager | Preserve the manifest and evidence targets in `resultPackage`. Change `Provenance.policy` in that package to a `Library` URI, then to a different Policy `DocumentReference` revision. In a separate run keep the correct policy and substitute a different `dis-ruleset`. | Each change causes rejection of the task result and withholding of all job output, even though the Provenance still covers precisely the selected output graph. |
| Requester | In the actual embedded job result, replace the policy URI with a `Library` URI or a different Policy `DocumentReference` revision while keeping all resource references valid. For a staged result, also run with a different ruleSet in the release record. | The Requester rejects each result and does not use the clinical output. |
{: .grid}

### Direct Hosted R5 References

Use the `grouped-fhir-r5-input-list` entry from the [UC-2 hosted artifact collection](Bundle-grouped-fhir-hosted-artifacts.html), the [R5 result package](Bundle-grouped-fhir-r5-output.html), and the UC-2 [input](examples/grouped-fhir/grouped-fhir-report-input.json) and [output](examples/grouped-fhir/grouped-fhir-report-output.json) DiagnosticReports with a synthetic R5 endpoint. Serve the Patient input and result resources linked from the [UC-2 walkthrough](examples-grouped-fhir-job.html#grouped-fhir-dispatch) at the revisions selected by the Lists. Verify that each retrieving actor requests the pinned revision with `fhirVersion=5.0` on a separate GET, confirms the release, validates the native payload, and checks the exact resource type, ID, and revision. Repeat with a version-specific endpoint that omits the parameter on its response and exposes an R5 CapabilityStatement. The R4 workflow resources remain independently valid.

Repeat with an unqualified R5 URL in the input List, a qualified reference on an R4 set, a missing revision, a conflicting response release, a wrong body revision, and an endpoint or response that cannot establish the requested release. Verify rejection or work-item failure as applicable and no partial job output. Repeat result verification with a Provenance target that drops the extension or identifies another revision. Verify that the receiver rejects each mismatched package. Run the same target comparison for staged release Provenance when applicable.

### Requester Validation of Staged Release Evidence

Test a De-Identification Requester with synchronous ITI-x1 and repeat with a completed ITI-x4 response if the Requester supports DIS-ASYNC-JOB. Give the Requester the [approved staged policy](DocumentReference-staged-patient.html) and its version-specific evidence URI independently of the result package. Derive the expected sequence from `stages` and their ordered `ruleSetRefs`. Run with Requester-carried content and with Manager-resolved content. Use the [staged Patient package](Bundle-staged-r4-patient-result.html) for the positive staged case. For a separate single-stage run, submit only the R4 set from [UC-2](examples-grouped-fhir-job.html#grouped-fhir-submission) under its own approved policy, `patient-name-removal|1.0`, and return the corresponding R4 set from the [UC-2 job result](Parameters-grouped-fhir-job-result.html). For the asynchronous run, adapt the [UC-1 staged cohort exchange](examples-bulk-fhir-cohort.html#submit-dispatch-and-retrieve) or use the compact [staged job submission](Task-staged-async-job.html) and the [preliminary](Task-staged-async-preliminary-task.html) and [advanced](Task-staged-async-advanced-task.html) task fixtures. Exercise both ITI-x7 polls and repeat with [recovery of a lost acceptance](examples-grouped-fhir-job.html#grouped-fhir-submission).

| Stimulus | Pass criteria |
|---|---|
| Return the single-stage and staged packages in their corresponding runs. Reorder the Bundle entries while preserving references and stage sequence values. | The Requester accepts both. It resolves the manifest and DIS Evidence by profile and reference, verifies the Manager's record for the staged set and selects only the final Patient. |
| Remove or duplicate the staged release record. Repeat with a missing ruleSet, duplicate sequence, altered order, wrong policy version or wrong Manager identity. | The Requester rejects the job result and does not use the clinical output. |
| Change the release record to reference an unresolved target or a bundled intermediate Patient that the List does not select. Repeat with missing or invalid DIS Evidence. | The Requester rejects the job result. The release record does not substitute for task evidence. |
| Complete both stages and revoke release authorization before the Manager responds. Repeat with a failure in one stage. | The Manager withholds the entire result, including the release record. |

<a name="standalone-local-clinical-export"> </a>

### Standalone Integrated Clinical Export

Use [UC-5](examples-standalone-export.html) with the [input document](Bundle-standalone-export-input.html) and [approved policy](DocumentReference-standalone-export-policy.html). Configure a local user with the authorized role and export purpose. Invoke processing and export through the Integrated actor’s local interface. Inspect the [example result document](Bundle-standalone-export-output.html) and [DIS Evidence Provenance](Provenance-standalone-export-evidence.html) as reference outputs. Run the procedure without external DIS transactions.

| Step | Pass criteria |
|---|---|
| Resolve and execute the local policy. | The exact approved policy revision executes the irreversible `local-name-removal` ruleSet. The Patient selected by the Composition has no `name` and retains `active = true`. |
| Validate the exported document and its reference graph. | The result validates as a FHIR R4 document Bundle with the Composition first and fresh document and resource identities as in the example. The Composition subject and section entry each resolve to the same exported Patient and the author resolves to the exported Organization. The references resolve within the output Bundle. |
| Inspect the exported evidence and local ATNA audit trail. | The Provenance conforms to DIS Evidence and identifies the exported Bundle, the exact Policy `DocumentReference` revision, `local-name-removal`, and the Integrated performer. It reports outcome `complete`, validation `valid` and mode `irreversible`. Its audit correlation identifier links to the local audit event for the same policy, ruleSet and outcome. |
| Repeat with the local role or purpose denied, an unapproved policy revision substituted, and an unresolved reference in the proposed output. | Each run produces a local denial or failure and no export. The actor produces no evidence claiming successful export for the failed attempt. |
{: .grid}

### Reversible Lookup Mapping

Cover both mandatory DIS-REVERSIBLE arrangements: salted hashing without a supplied table causes Manager mapping creation, maintenance, and persistence; supplied table causes authoritative direct-identifier replacement without mandatory Manager persistence. Test complete tables, missing entries before acceptance and after async acceptance, duplicate/ambiguous mappings, incompatible irreversible policy, unauthorized scope, no fallback generation, consistent patient identifier replacement and valid output references, task-scoped disclosure and terminal deletion. Missing entries must reject/fail the complete job and release no partial output. Inspect that source identifiers and mappings are absent from recipient-facing evidence, logs and error diagnostics.

### Cross-Community Consistency Prerequisites

For deployments claiming cross-community pseudonym consistency, inspect externally established identity resolution, shared-scope authorization and coordination of salt versions. For matching source identifier pairs, the same scope and salt version SHALL produce the same pseudonym across participating De-Identifiers. Cross-community prerequisites remain outside the DIS transaction test.

### Pseudonym Derivation and Policy Compatibility

Exercise the published salted and unsalted test vectors. Verify matching output across workers and retries using the same source identifier, scope and effective salt. Verify different salted scopes, rejection of an unauthorized scope, missing or incorrectly sized salts, and incompatible execution plan parameters. For patient identifier hashing, verify the replacement system and full digest. Verify that retained internal FHIR references resolve in the output.

For reversible patient hashing, verify the inline `generatedLookupTable` in synchronous ITI-x3 and asynchronous ITI-x7 completion. Validate the original-to-pseudonym pairs, resolved scope and Manager retention before release. Check that the supplied-table and irreversible patient workflows do not return a generated patient table. Verify that mapping artifacts and confidential salts stay out of recipient output, evidence, logs and errors.

### Encryption-Based Pseudonymization

Use the [AES-FF1 vector](draft-encryption-based-pseudonymization.html#ff1-interoperability-vector) with a Manager and two independent De-Identifiers. Provision the vector's public test key to the test actors for the assigned operations and publish matching capability entries.

| Stimulus | Pass criteria |
| --- | --- |
| Submit the approved reversible policy with the vector configuration. Dispatch both assignments and retry with the same pinned context. | Both workers produce `0863301760` under the configured namespace with valid references. The Manager's authorized reversal recovers `0000000014`. A worker result carries no generated table for encrypted identifiers. |
| Repeat with a missing configuration capability, an unavailable or unauthorized key version, and a supplied lookup table for the same payload set. | The Manager rejects each job before dispatch. |
| Send a task with a substituted configuration, scope, or namespace that conflicts with its authorized context, or an unavailable or unauthorized key. Repeat with an out-of-domain input identifier. | The De-Identifier rejects the inconsistent or unauthorized assignment or fails the out-of-domain input without partial output. |
| Repeat after a key rotation with a new output namespace. Attempt reversal with an unauthorized caller and with a value lacking trusted provenance. Inspect task results, evidence, and errors. | Authorized reversal uses the exact pinned context for each namespace. Unauthorized or unverified reversal fails. Key bytes and local key handles are absent from exchanged artifacts and diagnostics. |

### Persistent Lookup Table References

Check the DIS-LookupTable DocumentReference and DIS-LookupTableContent Binary profiles. Exercise literal and version-specific references, exact-version identifier resolution, inline JSON and Binary attachments, stable business identifiers and content-version masterIdentifier, policy/content scope agreement, current-status admission, unavailable or unauthorized retrieval, ambiguous identifiers, and changed bytes under a pinned identifier. Verify a job/retry uses one pinned snapshot and task subsets use distinct derived document identifiers with transforms provenance. Delete temporary snapshots and derived task artifacts without deleting the Requester's authoritative repository.

## Artifact Validation and Reporting

Use synthetic fixtures. Validate available FHIR artifacts and examples, compile FSH, check links and diagrams, and build the guide. Record actor, declared options, preconditions, inputs, observable expected behavior and pass/fail criteria for each procedure. Standalone Integrated actor review includes pipeline behavior as well as output/evidence inspection. Artifact validity alone does not demonstrate operational interoperability or de-identification adequacy.

The [Data Recipient and push-delivery proposal](issues.html#data-recipient-and-push-delivery) remains open. Assess standalone content conformance with the [local clinical export procedure](#standalone-local-clinical-export).

### Published UC-2 ODRL Examples

Decode the ODRL attachments for the R4 clinical set in the [UC-2 hosted artifact collection](Bundle-grouped-fhir-hosted-artifacts.html) and compare them with the [readable ODRL examples](examples-odrl.html#decoded-authorization-example). Verify that the Agreement, Policy Set, and Execution Plan Set match their readable JSON-LD, including the revision identifiers and rule order. Verify that the permission approves the Policy `DocumentReference` version carried by the job, and that the R4 mapping resolves the patient's structured `pd:Name` target to `Patient.name` while preserving the action and source rule reference.

### Published Lookup Table Examples

Validate the [published lookup table examples](volume-3-lookup-tables.html#3pxx52-worked-mapping-examples) against their declared FHIR profiles. Decode the Binary and inline attachments and check that they carry the same table. Check that the task-scoped example references the source version and contains only the assigned mappings. Validate the generated table and confirm that its pseudonym matches the salted test vector and the published Patient example.

## Informative Future Binding Feasibility

These checks support the draft DICOM and CDA design review. DIS conformance tests use published R4 or R5 processing payloads. The draft CDA check resolves an authorized DocumentReference to one CDA document and rejects the wrong index type.

### Mixed R5 and DICOM Job Procedure

Use the [mixed payload walkthrough](draft-native-payload-bindings.html#illustrative-mixed-fhir-and-dicom-job) once the DICOM binding is available for testing. Configure an R5-capable De-Identifier, a DICOM-capable De-Identifier, and an imaging endpoint with two authorized instances and an additional instance outside the manifest. Use one permit covering both sets and their approved policies.

| Step | Action | Expected result |
|------|--------|-----------------|
| 1 | Submit the inline R5 package and the version-specific imaging List in ITI-x1 with `Prefer: respond-async`. | The Manager returns `202 Accepted` and a polling URL. Both set-to-policy assignments are recorded under the job. |
| 2 | Inspect the two ITI-x3 requests and observe source retrieval. Repeat the imaging retrieval against the same job selection. | The clinical task receives the submitted R5 bytes. The imaging task uses the assigned endpoint and the same two SOP Instance UIDs on each attempt. The worker does not retrieve the unlisted instance. |
| 3 | Complete the clinical task while the imaging task remains in progress. Poll ITI-x4 with the Requester's credentials. | The Manager returns in-progress status and no payload results. The Requester cannot retrieve intermediate output through the result service. |
| 4 | Complete imaging and poll ITI-x4 again. | One successful response contains two `payloadResult` groups with the original set IDs. Verify that the clinical evidence resolves to the R4 wrapper, the draft imaging evidence resolves to the result index, and the manifest selects only the two de-identified DICOM instances. |
| 5 | Repeat with one imaging instance unavailable after acceptance and the clinical task successful. | The imaging task reports failure. ITI-x4 returns HTTP 422 with an `OperationOutcome`. Neither set is made available to the Requester. |
{: .grid}

<a name="draft-dpv-odrl-policy-cases"> </a>

<a name="dpv-odrl-policy-cases"> </a>

## DPV–ODRL Policy Cases

Apply these procedures to implementations claiming support for the [DPV–ODRL policy profile](volume-3-policy.html#dpv-odrl-policy-profile). Use the synthetic fixtures and the mapping for the declared FHIR release.

| Case | Procedure | Expected outcome |
| --- | --- | --- |
| Profile and context pairing | Submit a valid DPV–ODRL policy and plan. Repeat with the DIS version 1 context substituted, an extra context, or a mismatched policy or plan profile identifier. | Reject each invalid artifact before dispatch or execution, as applicable. |
| Target constraints | Repeat with a missing, duplicated, or unknown target operand, a concrete FHIRPath instead of the required category, role, and location, or an operator other than `eq`. | The Manager rejects the policy without dispatch. |
| All in-scope roles | Submit Policy A under Agreement A with the example manifest. | The Manager records the current R4 mapping revision and compiles the four applicable name selectors. The Mother's Maiden Name selector matches zero elements on this fixture. The De-Identifier removes every in-scope name, including the care provider's name. Evidence names the exact Policy A `DocumentReference` revision. |
| Care-provider exception | Submit Policy B under Agreement B. Repeat after reversing the serialized obligation array while retaining the explicit rule order and using a newly approved fixture revision. | Both executions preserve the assigned care-team Practitioner's name and remove the other names. The same individual represented as the Patient has their name removed on the Patient resource. |
| Shared datatype | In a versioned assignment with an ActivityDefinition and a Library, place a name in each resource’s contact and check the resource-local matches for a structured contact-person name rule. | The mapping contains one `ContactDetail.name` entry. The plan includes each eligible use site once, including `ActivityDefinition.contact.name` and `Library.contact.name`. |
| Optional element absent | Remove the contact name from a new version of the approved fixture and submit Policy A. | The supported contact selector matches zero elements. The other selected names are removed. |
| Unknown role | Run Policy B against new approved fixtures with an unresolved relevant care-team reference or incomplete evidence of the roster. Run Policy A against the same fixtures with verified inputs and mapped name locations. | Policy B fails before dispatch if role uncertainty could change the result. Policy A can apply the same action to all in-scope names regardless of role. |
| Mapping revision and scope | Compile a policy targeting a supported address, contact, or clinical category with the expanded R4 mapping. Repeat with a mapping revision that lacks the required coverage and with an unlisted location. | The R4 mapping supplies the mapped paths and is recorded in the plan. The Manager rejects cases whose required coverage is unsupported. |
| Verified subject | Apply the R4 `pd:MedicalHealth` target to condition or observation input with a verified Patient. Repeat with a definitively non-patient subject, with an unresolved subject, and with the all-person-roles target. | A verified Patient permits an ID-qualified resource-local selector. A verified non-patient subject does not match. Uncertainty that can alter an in-scope match fails compilation, including for all-person-roles. |
| Exact coded observations and extensions | Use a correctly coded height observation and a Patient birth place extension with the listed canonical URL. Repeat with a different code or extension URL and identical value types. | The Manager emits the selectors for the matching codes and URLs. The altered instances do not count as matches for those entries. |
| Unsupported category, role, or location | Add a rule for a category or role without an R4 mapping, request narrative or pixels, or expand the assignment to cover an unmapped structured name occurrence. | The Manager reports unsupported coverage before dispatch. |
| Conflicting actions | Compile test rules that keep a whole element and alter one of its descendants in a binding that maps both targets. | The execution fails without releasing partial output. Reordering rules gives the same failure. |
| Revision mismatch | Substitute a different policy revision under the same Agreement or tamper with a plan's mapping revision or assigned input reference. Substitute a different source policy reference in otherwise valid returned evidence. | The applicable stage rejects the mismatch. The Manager releases no result for the failed assignment. |
| Unsupported DICOM action | In an informative Annex E feasibility check, require `keep` on Performing Physician's Name while using a DICOM profile and options that require `X`. Repeat with `remove` on an attribute that must remain present. | The proposed binding rejects the incompatible action. Empty and absent attributes remain distinct outcomes. |
{: .grid}
