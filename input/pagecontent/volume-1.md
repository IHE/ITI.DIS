
The De-Identification Services (DIS) Profile defines a standardized, policy-governed workflow for de-identification of HL7 FHIR health data. DIS enables authorized requesters to submit de-identification jobs declaring approved de-identification policies and presenting data request authorization evidence, and to receive de-identified output with auditable provenance evidence. The profile supports both synchronous single-patient workflows (such as clinical pseudonymization before external lab ordering or cloud AI invocation) and asynchronous multi-patient cohort workflows (such as cross-border research studies or AI/ML training dataset preparation).

In modern federated data sharing and dataspace architectures, DIS operates as an **internal sovereign subsystem deployed within the Data Provider's infrastructure**. In these environments, an external Data Consumer negotiates access across a Dataspace Control Plane (establishing participant identity, data catalog discovery, and contract agreements). Once an approved data request is initiated, the Data Provider's internal data plane or gateway invokes DIS to fulfill required de-identification duties on sensitive health data within the provider's sovereign boundary before external data egress.

While motivated by emerging international and regional data sharing ecosystems—such as the European Health Data Space (EHDS / HealthData@EU) and the US Trusted Exchange Framework and Common Agreement (TEFCA)—**this baseline profile defines jurisdiction-neutral transactions and technical abstractions**. Formal regional profiles, legal compliance bindings, and specialized terminology maps are outside the scope of this baseline version and are deferred to future approved work items.

DIS is a **Workflow** profile. It defines four actors, four transactions, a data request authorization format, a policy execution model, an execution plan format, and a minimum evidence baseline. DIS begins after a data request has been approved — including risk assessment and approval of the exact, versioned de-identification policy to be applied — and the data request authorization has been issued. The Data Provider's governance authority or Control Plane owns privacy risk acceptance (such as statistical disclosure risk assessment under ISO/IEC 20889 relative to the recipient's usage context) and selects the concrete transformation policy; DIS actors operate strictly as deterministic executors and cryptographic attestors of that approved policy rather than unilaterally deciding or relaxing de-identification rules. Similarly, upstream patient-level eligibility and consent or opt-out filtering (for example, via HL7 FHIR `Consent`, IHE Privacy Consent on FHIR [PCF], or a secondary-use opt-out registry) occur prior to DIS job submission so that the Requester submits only the eligible target manifest. DIS does not standardize how a data request is submitted, reviewed, approved, issued, discovered, amended, revoked, or retired.

DIS uses HL7 FHIR R4 APIs and workflow resources for job submission, task dispatch, and status reporting. The `payloadBinding` code identifies the format of the source and result data. `DIS-FHIR-Payload` supports independently versioned FHIR R4 and R5 datasets over the R4 protocol. A future specification can define another payload format for the same R4 protocol.

Each processing payload explicitly identifies its format and version. De-Identifiers declare supported payload bindings and versions, and the Manager verifies compatibility before dispatch. Payloads whose version differs from the HL7 FHIR R4 protocol binding are carried or referenced using the payload binding's packaging rules rather than embedded as native resources in the HL7 FHIR R4 transaction envelope. Detailed version identification, packaging rules, and normative requirements are specified in the applicable actor, option, and transaction sections.

<a name="actors-and-transactions"> </a>

<a name="1pxx1-dis-actors-transactions-and-content-modules"> </a>

## 1:PXX.1 DIS Actors, Transactions, and Content Responsibilities

This section defines the actors, transactions, and content responsibilities in the DIS Profile.

DIS defines three deployment models for de-identification processing within the Data Provider's sovereign environment:

- **Distributed model** -- the De-Identification Requester (typically the Data Provider's Dataspace Connector, data plane orchestrator, or clinical export gateway) submits jobs to a De-ID Manager, which validates the policy, compiles an execution plan, and dispatches tasks to one or more De-Identifiers. This model supports staged execution with trust isolation between stages within the provider's infrastructure.
- **Integrated model with external Requester** -- the Integrated De-ID Manager/De-Identifier accepts jobs via ITI-x1, combines policy validation, execution plan compilation, and transformation execution within a single actor, and returns output to the Requester. The Integrated actor performs task processing internally.
- **Integrated standalone model** -- the Integrated De-ID Manager/De-Identifier operates without external transactions, producing conformant de-identified output and evidence through local invocation. This model supports lightweight workflows such as clinician-initiated document export (see [Use Case 5](#1pxx425-use-case-5-de-identified-health-data-export-content-conformance)).

Figure 1:PXX.1-1 shows the actors directly involved in the DIS Profile and the relevant transactions between them. The outer boundary represents the Integrated De-ID Manager/De-Identifier, which combines the De-ID Manager and De-Identifier into a single actor. ITI-x3 and ITI-x7 apply only to the distributed model.

<p><a href="dis-actors-and-transactions.png"><img src="dis-actors-and-transactions.png" alt="DIS actors and transactions" width="517" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.1-1: DIS Actor Diagram**

Table 1:PXX.1-1 lists the transactions for each actor directly involved in the DIS Profile. To claim compliance with this profile, an actor SHALL support all required transactions (labeled "R") and MAY support the optional transactions. Transactions labeled "C" (Conditional) are required when the corresponding option is declared.

<p id="tPXX.1-1" class="tableTitle"><strong>Table 1:PXX.1-1: DIS Profile - Actors and Transactions</strong></p>

| Actors | Transactions | Initiator or Responder | Optionality | Reference |
|--------|-------------|------------------------|-------------|-----------|
| De-Identification Requester | ITI-x1 Submit De-Identification Job | Initiator | R | ITI TF-2: 3.x1 |
|  | ITI-x4 Retrieve Job Output | Initiator | C (See Note 1) | ITI TF-2: 3.x4 |
| De-ID Manager | ITI-x1 Submit De-Identification Job | Responder | R | ITI TF-2: 3.x1 |
|  | ITI-x3 Submit De-Identification Task | Initiator | R | ITI TF-2: 3.x3 |
|  | ITI-x4 Retrieve Job Output | Responder | C (See Note 1) | ITI TF-2: 3.x4 |
|  | ITI-x7 Retrieve Task Output | Initiator | C (See Note 1) | ITI TF-2: 3.x7 |
| De-Identifier | ITI-x3 Submit De-Identification Task | Responder | R | ITI TF-2: 3.x3 |
|  | ITI-x7 Retrieve Task Output | Responder | C (See Note 1) | ITI TF-2: 3.x7 |
| Integrated De-ID Manager/De-Identifier | ITI-x1 Submit De-Identification Job | Responder | O (See Note 2) | ITI TF-2: 3.x1 |
|  | ITI-x4 Retrieve Job Output | Responder | C (See Note 1, Note 2) | ITI TF-2: 3.x4 |
{: .grid}

Note 1: *ITI-x4 is required when the Asynchronous Job Processing Option (DIS-ASYNC-JOB) is supported. ITI-x7 is required when the Asynchronous Task Processing Option (DIS-ASYNC-TASK) is supported. ITI-x4 enables the Requester to poll for job status and output. ITI-x7 enables the Manager to poll the De-Identifier for task status and output. ITI-x7 does not apply to the Integrated De-ID Manager/De-Identifier.*

Note 2: *The Integrated De-ID Manager/De-Identifier MAY operate standalone without external transactions (content conformance only). When ITI-x1 is supported, the Integrated actor accepts jobs from an external De-Identification Requester. ITI-x4 is required when both ITI-x1 and DIS-ASYNC-JOB are supported.*

Table 1:PXX.1-2 summarizes each actor's required content responsibilities. All actors SHALL support the FHIR payload binding (`DIS-FHIR-Payload`) for their respective roles. Table 1:PXX.1-1 defines which transactions apply.

<p id="tPXX.1-2" class="tableTitle"><strong>Table 1:PXX.1-2: DIS Profile - Actors and Content Responsibilities</strong></p>

| Actor | Required content responsibilities | Volume 3 specifications |
|-------|-----------------------------------|-------------------------|
| De-Identification Requester | Reads the approved policy and identifies it by canonical URL and version. May carry the approved policy content as permitted by ITI-x1. Supplies or identifies the FHIR processing targets and receives output and evidence. | [Policy](volume-3-policy.html#de-identification-policy), [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding), [evidence](volume-3-evidence.html#evidence-baseline) |
| De-ID Manager | Resolves and validates the approved policy, prepares the execution plan, assigns the FHIR processing targets, and assembles and releases the validated output and evidence. | [Policy](volume-3-policy.html#de-identification-policy), [execution plan](volume-3-execution-plan.html#execution-plan-content), [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding), [evidence](volume-3-evidence.html#evidence-baseline) |
| De-Identifier | Receives and applies the compiled execution plan to the assigned FHIR targets. Produces de-identified output and evidence. | [Execution plan](volume-3-execution-plan.html#execution-plan-content), [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding), [evidence](volume-3-evidence.html#evidence-baseline) |
| Integrated De-ID Manager/De-Identifier | Validates the approved policy, prepares and applies the execution plan, and produces validated FHIR output and evidence. The same content requirements apply to standalone operation. | [Policy](volume-3-policy.html#de-identification-policy), [execution plan](volume-3-execution-plan.html#execution-plan-content), [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding), [evidence](volume-3-evidence.html#evidence-baseline) |
{: .grid}

The [reversible lookup table specification](volume-3-lookup-tables.html#protected-lookup-tables) applies where the selected reversible pseudonymization arrangement requires a table. The FHIR payload binding supports independently versioned R4 and R5 payloads.

### 1:PXX.1.1 Actors

The actors in this profile are described in more detail in the sections below.

<a name="de-identification-requester"> </a>

#### 1:PXX.1.1.1 De-Identification Requester

The De-Identification Requester submits a de-identification job to the De-ID Manager with the version-pinned data request authorization `DocumentReference` (optionally carrying an upstream agreement correlation identifier such as a DSP `agreementId` or ODRL `uid`) and each selected payload set with its approved policy canonical and version. In synchronous mode, the Requester receives the result for each payload set in the ITI-x1 response, either as an inline result package or as an authorized HTTPS URL to retrieve it. In asynchronous mode, the Requester polls for job status and results via ITI-x4.

In federated dataspace deployments, the De-Identification Requester is typically operated by the Data Provider (for example, as the Data Plane component of a Dataspace Connector or internal integration gateway). In this role, it acts upon an externally agreed transfer request, initiates the ITI-x1 job locally against the provider's repositories, and retrieves the verified, de-identified payload for egress to the authorized recipient.

DIS does not standardize how the Requester obtains or discovers a de-identification policy. The Requester declares the approved policy for each payload set by canonical URL and version in ITI-x1. Implementers MAY use any mechanism that produces a valid policy, including local configuration, administrative provisioning, bilateral agreement, or integration with an external policy management system.

<a name="de-id-manager"> </a>

#### 1:PXX.1.1.2 De-ID Manager

The De-ID Manager receives de-identification jobs via ITI-x1, deterministically validates the data request authorization `DocumentReference` (and any detached `Provenance` signature) and verifies that each payload set's policy matches the policy approved in the authorization, prepares an execution plan `DocumentReference` for each assigned ruleSet and payload set, dispatches de-identification tasks to De-Identifiers via ITI-x3, and returns de-identified output and verifiable `Provenance` evidence to the Requester.

The De-ID Manager retains persistent custody of Manager-managed identity mappings and reversibility records; a Requester may retain and supply its own lookup table for reversible jobs (§1:PXX.2.2). Whether these records are persisted depends on the declared reversibility mode (see [1:PXX.2.2](#1pxx22-reversible-pseudonymization-option) and [1:PXX.2.6](#1pxx26-irreversible-de-identification-option)). See [1:PXX.4.1](#1pxx41-concepts) for the policy model, four-point validation, and policy variants. See [1:PXX.5.4](#1pxx54-reversibility-material-custody) for custody obligations.

<a name="de-identifier"> </a>

#### 1:PXX.1.1.3 De-Identifier

The De-Identifier executes assigned de-identification tasks received via ITI-x3. It applies supplied lookup mappings or derives pseudonyms and other transformation values under the execution plan. Its deployment manages the confidential salts for scoped patient identifier hashing. The Manager validates authorization and scope, and retains mappings when required for reversal. For reversible Manager-managed patient hashing, the De-Identifier returns the generated mappings in a protected DIS Lookup Table. It deletes task-local mapping material at task termination. The Integrated actor performs both roles internally.

A De-Identifier SHALL declare its [reversibility options and FHIR processing capabilities](volume-3-fhir-addressing.html#fhir-processing-capabilities). The De-ID Manager SHALL verify both declarations before dispatching an ITI-x3 task.

<a name="integrated-de-id-manager-de-identifier"> </a>

#### 1:PXX.1.1.4 Integrated De-ID Manager/De-Identifier

The Integrated De-ID Manager/De-Identifier combines the functionality of the De-ID Manager and the De-Identifier into a single actor. The Integrated actor performs task processing internally.

The Integrated De-ID Manager/De-Identifier validates de-identification policies, compiles validated policy into execution plans, executes the plans internally, and produces de-identified output and provenance evidence. It performs all Manager obligations (policy validation, execution plan compilation, reversibility material custody) and all De-Identifier obligations (transformation execution, evidence production, capability declaration) within a single actor.

The Integrated De-ID Manager/De-Identifier MAY operate standalone without external transactions, producing conformant de-identified output and evidence through local invocation. When ITI-x1 is supported, the Integrated actor accepts jobs from an external De-Identification Requester and delivers results through the synchronous ITI-x1 response or through ITI-x4 polling when both participants support DIS-ASYNC-JOB and the Requester asks for asynchronous processing.

The Integrated De-ID Manager/De-Identifier follows the same mapping arrangements and custody obligations as the De-ID Manager, including locally supplied lookup tables in standalone mode. Whether these records are persisted depends on the declared reversibility mode. Manager-managed persistent mappings remain within the integrated actor's trust boundary; supplied lookup tables follow §1:PXX.2.2.

An Integrated De-ID Manager/De-Identifier SHALL declare its [reversibility options and FHIR processing capabilities](volume-3-fhir-addressing.html#fhir-processing-capabilities) and check compatibility before local execution. Staged execution is performed internally; the integrated actor compiles and executes each ruleSet (and stage, when staging is declared) in sequence without externalizing the dispatch.

### 1:PXX.1.2 Transaction Descriptions

The transactions in this profile are summarized in the sections below.

#### 1:PXX.1.2.1 Submit De-Identification Job [ITI-x1]

The Requester submits a de-identification job with the data request authorization and identifies the approved policy for each payload set. The De-ID Manager or Integrated actor validates the submission and orchestrates processing. In synchronous mode, the response returns one result per payload set, with each result package delivered inline or by authorized HTTPS URL. In asynchronous mode, acceptance provides a polling URL for ITI-x4.

For more details see the detailed [transaction description](volume-2.html#23x1-submit-de-identification-job-iti-x1).

#### 1:PXX.1.2.2 Submit De-Identification Task [ITI-x3]

The De-ID Manager dispatches a de-identification task to a De-Identifier with the execution plan for one ruleSet applied to one payload set. In synchronous mode, the De-Identifier returns the result package inline or by authorized HTTPS URL. In asynchronous mode, acceptance provides a polling URL for ITI-x7.

For more details see the detailed [transaction description](volume-2.html#23x3-submit-de-identification-task-iti-x3).

#### 1:PXX.1.2.3 Retrieve Job Output [ITI-x4]

This transaction is used by the De-Identification Requester to retrieve the status and output of a previously submitted asynchronous job. The Requester can also request cancellation of an accepted asynchronous job.

For more details see the detailed [transaction description](volume-2.html#23x4-retrieve-job-output-iti-x4).

#### 1:PXX.1.2.4 Retrieve Task Output [ITI-x7]

The De-ID Manager polls the De-Identifier for the status of an accepted asynchronous task and retrieves its output and evidence when available. The Manager can also request cancellation of an accepted asynchronous task. This transaction is required when the Asynchronous Task Processing Option (DIS-ASYNC-TASK) is supported. It does not apply to the Integrated De-ID Manager/De-Identifier.

For more details see the detailed [transaction description](volume-2.html#23x7-retrieve-task-output-iti-x7).

<a name="actor-options"> </a>

## 1:PXX.2 DIS Actor Options

Options that may be selected for each actor in this profile are listed in Table 1:PXX.2-1 below. Dependencies between options when applicable are specified in notes. See [Mandatory Baseline](#1pxx21-mandatory-baseline) for requirements that apply independently of the actor options.

<p id="tPXX.2-1" class="tableTitle"><strong>Table 1:PXX.2-1: DIS Profile - Actor Options</strong></p>

| Actor | Option Name | Reference |
|-------|-------------|-----------|
| De-Identification Requester | Asynchronous Job Processing (DIS-ASYNC-JOB) | [1:PXX.2.4](#1pxx24-asynchronous-job-processing-option) |
| De-ID Manager | Asynchronous Job Processing (DIS-ASYNC-JOB) | [1:PXX.2.4](#1pxx24-asynchronous-job-processing-option) |
| De-ID Manager | Asynchronous Task Processing (DIS-ASYNC-TASK) | [1:PXX.2.5](#1pxx25-asynchronous-task-processing-option) |
| De-ID Manager | Irreversible De-Identification (DIS-IRREVERSIBLE) | [1:PXX.2.6](#1pxx26-irreversible-de-identification-option) |
| De-ID Manager | Reversible Pseudonymization (DIS-REVERSIBLE) | [1:PXX.2.2](#1pxx22-reversible-pseudonymization-option) |
| De-Identifier | Asynchronous Task Processing (DIS-ASYNC-TASK) | [1:PXX.2.5](#1pxx25-asynchronous-task-processing-option) |
| De-Identifier | Irreversible De-Identification (DIS-IRREVERSIBLE) | [1:PXX.2.6](#1pxx26-irreversible-de-identification-option) |
| De-Identifier | Reversible Pseudonymization (DIS-REVERSIBLE) | [1:PXX.2.2](#1pxx22-reversible-pseudonymization-option) |
| Integrated De-ID Manager/De-Identifier | Asynchronous Job Processing (DIS-ASYNC-JOB) | [1:PXX.2.4](#1pxx24-asynchronous-job-processing-option) |
| Integrated De-ID Manager/De-Identifier | Irreversible De-Identification (DIS-IRREVERSIBLE) | [1:PXX.2.6](#1pxx26-irreversible-de-identification-option) |
| Integrated De-ID Manager/De-Identifier | Reversible Pseudonymization (DIS-REVERSIBLE) | [1:PXX.2.2](#1pxx22-reversible-pseudonymization-option) |
{: .grid}

Table 1:PXX.2-2 summarizes the options and their applicability per actor.

<p id="tPXX.2-2" class="tableTitle"><strong>Table 1:PXX.2-2: DIS Profile - Option Matrix</strong></p>

| Option | Requester | Manager | De-Identifier | Integrated Manager/De-Identifier | Dependency / obligation |
|--------|-----------|---------|---------------|-----------------------------------|-------------------------|
| DIS-ASYNC-JOB | Optional | Optional | Not applicable | Optional | Asynchronous job processing. Both participating Requester and Manager (or Integrated actor) support ITI-x4 polling and job cancellation. For the Integrated actor, DIS-ASYNC-JOB requires ITI-x1. |
| DIS-ASYNC-TASK | Not applicable | Optional | Optional | Not applicable | Asynchronous task processing. Both participating Manager and De-Identifier support ITI-x7 polling and task cancellation. |
| DIS-IRREVERSIBLE | Not applicable | See Note 1 | See Note 1 | See Note 1 | Processing without a DIS-maintained reverse mapping. |
| DIS-REVERSIBLE | Not applicable | See Note 1 | See Note 1 | See Note 1 | Supports Manager-managed mappings and Requester-supplied lookup tables. Implementations may also support AES-FF1. |
{: .grid}

Note 1: *The De-ID Manager, De-Identifier, and Integrated De-ID Manager/De-Identifier SHALL each declare at least one of DIS-IRREVERSIBLE or DIS-REVERSIBLE and MAY declare both. Each job uses one mode across all payload sets and tasks. In distributed processing, the Manager selects De-Identifiers that support the job's mode.*

### 1:PXX.2.1 Mandatory Baseline

All DIS actors SHALL support the [HL7 FHIR payload support](#1pxx23-hl7-fhir-payload-binding) (`DIS-FHIR-Payload`) for their respective roles.

External DIS transactions SHALL use the HL7 FHIR R4 protocol binding. Synchronous job processing via ITI-x1 applies to the De-Identification Requester, De-ID Manager, and externally invoked Integrated De-ID Manager/De-Identifier. Synchronous task dispatch via ITI-x3 applies to the De-ID Manager and De-Identifier. The associated workflow resources use R4 (`Task` for submissions, `DocumentReference` for authorizations, policies, and execution plans, `List` for manifests, `Parameters` for result responses, `Bundle` for result packages, `Provenance` for cryptographic signatures and de-identification evidence, and `OperationOutcome` for errors). The Integrated actor may operate standalone under [content conformance](#1pxx41-concepts) through local invocation.

### 1:PXX.2.2 Reversible Pseudonymization Option

The Reversible Pseudonymization Option (DIS-REVERSIBLE) requires the De-ID Manager (or Integrated De-ID Manager/De-Identifier) to support both Manager-managed mappings and Requester-supplied lookup tables. These are the two required mechanisms. An implementation MAY also support the [AES-FF1 method](draft-encryption-based-pseudonymization.html) when the approved reversible policy selects it.

When reversible mode is selected for a job, the Manager SHALL:

- **No lookup table supplied:** validate and retain the generated lookup table or equivalent identity records needed for authorized reversal before releasing job output when the policy uses salted hashing. For AES-FF1, retain the protected reversal context defined by that method. Manager-managed mappings remain under the Manager's persistent custody.
- **Lookup table supplied:** resolve the supplied reference to a persistent identified lookup-table resource, pin its exact content for the job, and validate and use the Requester's lookup table for direct identifiers requiring reversible mapping. The supplied mappings are authoritative for that job; the Manager SHALL NOT substitute generated pseudonyms or add missing entries. Persistent retention by the Manager is not required. Temporary copies SHALL be deleted at job termination unless retention is explicitly authorized.
- For a Requester-supplied table, verify that each direct identifier requiring mapping has exactly one applicable entry. Missing or ambiguous entries SHALL cause synchronous rejection when discovered before acceptance. If discovered after asynchronous acceptance, the Manager SHALL mark the job failed. In either case, no partial output SHALL be released.
- Require the approved policy to authorize lookup-backed replacement for the affected direct identifiers. A supplied table SHALL NOT override a hash, encryption, or fixed-value rule; incompatible policy/table combinations SHALL be rejected without silently rewriting the approved policy.
- Require the De-Identifier to apply patient identifier mappings consistently and protect lookup tables as sensitive identity-linking material.

A De-Identifier declaring DIS-REVERSIBLE SHALL support task-scoped lookup-backed replacement as well as deterministic pseudonym derivation for Manager-managed mappings. The Manager SHALL supply only the entries required by the assigned task over a protected channel. The De-Identifier SHALL use them only for that task and delete them at task termination. Lookup-backed replacement uses the `replace` action. See Volume 3 for the lookup-table content binding.

UC-3 and UC-4 illustrate authorized, implementation-defined access to the Manager's mapping service for patient association. Such access returns only the resolution result needed by the EHR and does not export the identity table or pseudonym index. DIS does not standardize this interaction or introduce a re-identification transaction.

<a name="1pxx23-hl7-fhir-payload-option"> </a>

<a name="1pxx23-hl7-fhir-payload-binding"> </a>

### 1:PXX.2.3 HL7 FHIR Payload Support

The mandatory FHIR format (`DIS-FHIR-Payload`) covers independently versioned FHIR R4 and R5 payloads. Actors declare the releases they support. Volume 3 specifies [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding), [FHIR addressing and processing](volume-3-fhir-addressing.html), and [de-identification evidence](volume-3-evidence.html#evidence-baseline).

<a name="additional-payload-binding-conformance"> </a>

A future DIS supplement that defines another normative payload binding may allow an actor to claim conformance for that binding alone. Actors exchanging a payload set must support the binding declared for that set in their respective roles. A non-FHIR payload binding can use the same HL7 FHIR R4 protocol for external DIS transactions.

#### 1:PXX.2.3.1 Baseline Execution Plan

DIS-FHIR-Payload defines a baseline execution plan model for HL7 FHIR payloads: flat, ordered rule lists encoded as canonical `application/ld+json` ODRL 2.2 Sets carried inside HL7 FHIR R4 `DocumentReference` resources (optionally accompanied by a detached `Provenance.signature` JWS attestation). Baseline execution plans SHALL NOT require policy composition, condition evaluation, cross-element constraints, conflict resolution strategies, or selector specificity rules. The full Composable Execution Plan (DIS-EXE1), including these features, is outside the scope of this supplement.

The De-ID Manager dispatches a separate execution plan for each ruleSet through ITI-x3. When the policy declares stages, the Manager groups ruleSet dispatch by stage ordering. When stages are absent, the Manager follows the single-stage execution rules in [Volume 3](volume-3-policy.html#3pxx13-policy-rules-json-structure).

The execution plan model is payload-specific. Each payload binding defines its own execution plan structure appropriate to its data standard. The policy layer, not the execution plan, serves as the cross-payload abstraction for de-identification requirements.

#### 1:PXX.2.3.2 Cross-Version Payload Support

DIS-FHIR-Payload supports processing payloads whose HL7 FHIR version differs from the HL7 FHIR R4 protocol binding. Through the same R4 transactions, actors can submit HL7 FHIR R5 processing payloads. This cross-version support rests on four design properties:

- **Version identification** -- each processing payload SHALL explicitly identify its HL7 FHIR version. De-Identifiers SHALL declare which payload versions they support, and the Manager SHALL verify compatibility before dispatch. HL7 FHIR payloads SHALL be validated against their declared version.
- **Version-safe packaging** -- an HL7 FHIR payload whose version differs from the HL7 FHIR R4 protocol binding is carried or referenced using the payload binding's packaging rules. It SHALL NOT be embedded as a native resource of the payload version in the HL7 FHIR R4 transaction envelope. Packaging patterns are specified in the [FHIR payload delivery](volume-3-payload-bindings.html#fhir-payload-binding).
- **Version-neutral policy targets** -- DIS uses the [DPV–ODRL policy profile](volume-3-policy.html#dpv-odrl-policy-profile). The Manager compiles targets using the DPV Category Mapping for the assigned payload release, [FHIR R4](volume-3-execution-plan.html#fhir-r4-dpv-mapping) or [FHIR R5](volume-3-execution-plan.html#fhir-r5-dpv-mapping).
- **Evidence across versions** -- de-identification evidence is represented as HL7 FHIR R4 Provenance (protocol layer, not payload). The evidence model does not depend on the payload's HL7 FHIR version.

HL7 FHIR R4 protocol resources (`Task`, `DocumentReference`, `List`, `Parameters`, `Provenance`, `OperationOutcome`, `Bundle` used for workflow packaging) remain HL7 FHIR R4 regardless of the payload version.

### 1:PXX.2.4 Asynchronous Job Processing Option

The Asynchronous Job Processing Option (DIS-ASYNC-JOB) enables the De-Identification Requester and De-ID Manager (or Integrated actor) to support asynchronous job-level workflows. The Requester submits an asynchronous ITI-x1 request and uses ITI-x4 to poll for job status and retrieve de-identified output and evidence.

Both the participating Requester and Manager (or Integrated actor) SHALL declare DIS-ASYNC-JOB and SHALL support ITI-x4 (Retrieve Job Output). The Integrated actor SHALL support ITI-x1 when declaring DIS-ASYNC-JOB. This option is required for multi-patient cohort workflows where processing time exceeds the request timeout. HTTP-level message semantics are specified in the ITI-x1 and ITI-x4 [transaction descriptions](volume-2.html).

Support for DIS-ASYNC-JOB includes the ITI-x4 job cancellation interaction. The Requester SHALL support sending an authorized cancellation request. The Manager and externally invoked Integrated actor SHALL handle authorized cancellation requests. The Manager SHALL reject cancellation of an active job while an original synchronous submission remains in flight. If the exchange ends without a definitive response, the Manager can accept cancellation and SHALL use recovery to establish the assignment’s outcome. On acceptance, the Manager SHALL stop new dispatch and local work, withhold job results, and cancel outstanding asynchronous assignments. The Integrated actor handles its local work. See the [job cancellation requirements](volume-2.html#job-cancellation).

### 1:PXX.2.5 Asynchronous Task Processing Option

The Asynchronous Task Processing Option (DIS-ASYNC-TASK) enables the De-ID Manager and De-Identifier to support asynchronous task-level workflows. For an asynchronous ITI-x3 exchange, the De-ID Manager uses ITI-x7 (Retrieve Task Output) to poll for task status and retrieve output and evidence upon successful completion.

Both the participating De-ID Manager and De-Identifier SHALL declare DIS-ASYNC-TASK and SHALL support ITI-x7 polling and cancellation. The Manager SHALL support sending an authorized cancellation request and the De-Identifier SHALL handle it for any accepted asynchronous task. See the [task cancellation requirements](volume-2.html#task-cancellation). This option does not apply to the Integrated De-ID Manager/De-Identifier.

Asynchronous job and task processing can be selected independently. A Manager may support asynchronous jobs without asynchronous tasks, or asynchronous tasks without asynchronous jobs.

### 1:PXX.2.6 Irreversible De-Identification Option

The Irreversible De-Identification Option (DIS-IRREVERSIBLE) requires that, when irreversible mode is selected for a job, the Manager SHALL NOT create or persist a reverse-mapping table and SHALL NOT retain identity tables or pseudonym indices after job completion. The De-Identifier generates and applies one-way pseudonyms under the authorized derivation contract and deletes task-local secrets and linking material at termination. Supplied reversible lookup tables are not permitted in this mode.

Irreversible mode denotes the absence of a DIS-maintained reverse-mapping capability; it does not guarantee that individuals cannot be identified through other information. Retained derivation secrets may permit reproduction and matching against candidate identities. The authorized policy SHALL specify the consistency scope. The De-Identifier’s deployment manages the salt version and protected retention within the authorized scope. It SHALL retire job-scoped material at job termination so that it cannot be used for another job. Material retained for authorized cross-job consistency SHALL be protected, scoped and destroyed when the authorized retention period ends. Such retention SHALL NOT include a patient-to-pseudonym index and SHALL be disclosed as a limitation of the irreversible-mode claim.

At least one of DIS-IRREVERSIBLE or DIS-REVERSIBLE SHALL be declared by the De-ID Manager, De-Identifier, and Integrated De-ID Manager/De-Identifier. An actor MAY declare both options to indicate it supports both modes.

Each job SHALL use one reversibility mode for all its payload sets and de-identification tasks. Different payload sets MAY use different approved policies. All policies used in the job SHALL declare the same reversibility mode.

<a name="required-groupings"> </a>

## 1:PXX.3 DIS Required Actor Groupings

An actor from this profile (Column 1) SHALL implement all applicable transaction and content requirements in this profile ***in addition to*** ***<u>all</u>*** of the requirements for the grouped actor (Column 2). Table 1:PXX.3-1 lists the required actor groupings.

<p id="tPXX.3-1" class="tableTitle"><strong>Table 1:PXX.3-1: DIS Profile - Required Actor Groupings</strong></p>

| DIS Actor | Actor to be grouped with | Reference | Content Bindings Reference |
|-----------|--------------------------|-----------|---------------------------|
| De-Identification Requester | ATNA / Secure Application | [ITI TF-1: 9](https://profiles.ihe.net/ITI/TF/Volume1/ch-9.html) | -- |
| De-Identification Requester | IUA / Authorization Client for ITI-x1 and applicable ITI-x4 interactions | [IUA](https://profiles.ihe.net/ITI/IUA/) | -- |
| De-ID Manager | ATNA / Secure Node or Secure Application | [ITI TF-1: 9](https://profiles.ihe.net/ITI/TF/Volume1/ch-9.html) | -- |
| De-ID Manager | IUA / Resource Server for ITI-x1 and applicable ITI-x4 interactions | [IUA](https://profiles.ihe.net/ITI/IUA/) | -- |
| De-ID Manager | IUA / Authorization Client for ITI-x3 and applicable ITI-x7 interactions | [IUA](https://profiles.ihe.net/ITI/IUA/) | -- |
| De-Identifier | ATNA / Secure Node or Secure Application | [ITI TF-1: 9](https://profiles.ihe.net/ITI/TF/Volume1/ch-9.html) | -- |
| De-Identifier | IUA / Resource Server for ITI-x3 and applicable ITI-x7 interactions | [IUA](https://profiles.ihe.net/ITI/IUA/) | -- |
| Integrated De-ID Manager/De-Identifier | ATNA / Secure Node or Secure Application | [ITI TF-1: 9](https://profiles.ihe.net/ITI/TF/Volume1/ch-9.html) | -- |
| Integrated De-ID Manager/De-Identifier, when externally invoked | IUA / Resource Server for ITI-x1 and applicable ITI-x4 interactions | [IUA](https://profiles.ihe.net/ITI/IUA/) | -- |
{: .grid}

DIS actors SHALL use the ATNA groupings specified in Table 1:PXX.3-1. The Requester groups with Secure Application. The Manager, De-Identifier, and Integrated actor each group with Secure Node or Secure Application.

The IUA groupings apply to the external DIS transactions the actor supports. A standalone Integrated actor makes its content conformance claim without an external job interface. Apply the [shared transaction authorization rules](volume-2.html#transaction-authorization) to submission, recovery, polling and cancellation.

<a name="overview"> </a>

## 1:PXX.4 DIS Overview

This section shows how the transactions of the DIS Profile are combined to address the use cases.

### 1:PXX.4.1 Concepts

<a name="job-and-execution-task"></a>

#### 1:PXX.4.1.1 De-Identification Job and De-Identification Task

A **de-identification job** is the work covered by one approved data request. For distributed processing, the De-ID Manager divides the job into one or more **de-identification tasks** and assigns them to De-Identifiers. A task applies one ruleSet to one payload set or an assigned subset. An Integrated De-ID Manager/De-Identifier performs those assignments locally.

For example, [UC-2](#uc-2) uses one job for R4 clinical and laboratory records and R5 CT diagnostic reports. The Manager assigns a task for each set and delivers both validated results together. Volume 2 describes [job submission](volume-2.html#23x1-submit-de-identification-job-iti-x1), [task submission](volume-2.html#23x3-submit-de-identification-task-iti-x3), and [assignment correlation](volume-2.html#assignment-correlation).

#### 1:PXX.4.1.2 Policy, Payload, and Evidence

**Policy and authorization.** In ITI-x1 the [Data Request Authorization](volume-3-authorization.html#data-request-authorization) is a canonical ODRL 2.2 Agreement (`application/ld+json`) carried in a versioned FHIR R4 `DocumentReference` (using FMM 3 `DocumentReference` rather than `Contract` to preserve interoperability across FHIR R4, R5, and R6), with cryptographic integrity attested by a detached FHIR `Provenance` signature (JWS). The embedded ODRL JSON-LD document is the single source of truth; DIS does not mirror ODRL rules into parallel FHIR structural fields. In federated dataspace transfers, implementations separate two distinct policy scopes to preserve clean W3C ODRL 2.2 party-role semantics:

- **External bilateral dataspace agreement (Data Provider → Data Consumer):** Negotiated across the Dataspace Control Plane between the Data Provider (`assigner`) and Data Consumer (`assignee`), governing downstream usage permissions, prohibitions, and retention obligations while referencing the required pre-egress de-identification duty or approved policy version (via a permission duty or asset-collection refinement) and an agreement identifier (`agreementId`). DIS does not model a full Dataspace Protocol `ContractAgreement`.
- **Internal DIS Data Request Authorization (Governance Authority / Control Plane → De-Identification Requester):** Presented in ITI-x1 via a version-pinned `DocumentReference` reference (`Task.input[authorization].valueReference`) within the Data Provider's sovereign boundary, optionally carrying the external `agreementId` or ODRL `uid` in `valueReference.identifier` (`urn:ietf:rfc:3986`) and binding participant organizations (identified by URIs or W3C Decentralized Identifiers [DIDs]), the approved scope, purpose, recipient, and exact de-identification policy revision required to execute `dis:deIdentify` before egress.

Separating these scopes avoids ODRL `assigner`/`assignee` role inversion between pre-egress provider duties and post-egress consumer obligations. Each payload set selects one permission in the DIS Agreement, and a job has one recipient organization across all sets. The Manager checks that the selected processing mode can deliver the complete result to an [eligible caller](volume-3-authorization.html#job-result-recipient) before admitting the job. Because W3C ODRL 2.2 uses RDF open-world semantics, DIS actors evaluate authorization grants and policies strictly within a **closed-world, default-deny** enforcement boundary: absent, unrecognized, expired, or unverifiable grants or rules result in job rejection and withheld output rather than implicit permission. The policy and compiled execution plan are ODRL Sets carried in their respective FHIR R4 `DocumentReference` resources, optionally paired with detached `Provenance` signatures (JWS). Policies can be reused across approved requests. The Manager verifies that the policy matches the exact approved version and is authentic, valid, and current before processing. The Requester can supply signed policy content directly in `Task.contained` (as a `DISPolicy` `DocumentReference` with an optional detached `DISSignatureProvenance` `Provenance`), or the Manager can resolve the approved version. A DPV–ODRL policy identifies information by category (using W3C Data Privacy Vocabulary categories), person role, and location. The Manager compiles these high-level privacy categories into a concrete execution plan for the assigned payload. See [policy delivery, validation, and compilation](volume-3-policy.html#3pxx14-policy-delivery-and-validation).

**Staged processing.** A policy can group rules into ruleSets and place them in successive stages. The Manager can assign stages to different De-Identifiers to limit what each receives. For example, [UC-1](#1pxx421-use-case-1-cross-border-epidemiological-study-using-ips) pseudonymizes direct identifiers before a later stage reduces birth dates to year precision. The Manager validates the output of each stage before passing it to the next. See [execution plan assembly](volume-3-execution-plan.html#execution-plan-assembly), [staged job execution](volume-2.html#staged-job-execution), and [staged release evidence](volume-3-evidence.html#staged-release-evidence).

<a id="tPXX.4-2"></a>

**Transformation scope.** DIS supports policy-specified record-level actions such as removal, pseudonymization, and reducing the precision of dates or numbers. The same actions can be applied to a cohort. Dataset-level statistical disclosure control, such as suppressing small cells based on cohort statistics, is outside the scope of this supplement. Where such assessment is required, it takes place separately from the DIS workflow. See the [core action catalog and ISO/IEC 20889 classifications](volume-3-policy.html#3pxx131-action-catalog).

**Reversibility and consistency.** An approved policy may require reversible pseudonyms or processing without a DIS-maintained reverse mapping. For reversible work, the Manager retains the mappings it manages or uses an authoritative Requester-supplied lookup table. The approved policy determines where consistent pseudonyms may be reused, such as within a job or across authorized jobs. See the [reversibility options](#1pxx22-reversible-pseudonymization-option), [custody requirements](#1pxx54-reversibility-material-custody), and [pseudonymization rules](volume-3-policy.html#3pxx123-patient-identifier-pseudonymization).

**Payloads and delivery.** A job may cover several payload sets under one authorization, each with its own approved policy and data release. DIS supports FHIR R4 and R5 processing payloads over an R4 workflow. Manifests align with **W3C DCAT-3 Distribution** (`dcat:Distribution`) semantics, referencing resources or prepared Bulk Data files (such as FHIR NDJSON) to process, accompanied by content integrity digests (`spdx:checksum` / SHA-256). The Manager matches each set to a compatible De-Identifier before dispatch and releases the results together after validation. A failed job releases no partial dataset. See [payload set delivery](volume-3-payload-bindings.html#payload-set-delivery), [Bulk Data delivery](volume-3-fhir-delivery.html#3pxx3224-bulk-file-manifests-and-authorized-retrieval), and [result release](volume-2.html#job-result-release).

**Evidence and conformance.** The De-Identifier produces Provenance evidence of the work performed. The Manager validates the results and their evidence before release. The Requester receives the evidence with the de-identified output. In distributed and dataspace environments, this evidence functions as a **verifiable attestation**, cryptographically binding the source payload digests, policy revision, and resulting payload digests, and may be digitally signed by the De-ID Manager (`Provenance.signature`). In a standalone deployment, the Integrated actor produces and validates the output and evidence locally and claims content conformance. When it supports external job submission, it also claims transaction conformance for its supported exchanges. In the distributed model, each actor claims conformance for its own transactions, and the Manager is responsible for the combined output. See [de-identification evidence](volume-3-evidence.html#evidence-baseline) and the [actor and transaction table](#tPXX.1-1).

**Payload delivery across formats.** The R4 workflow can carry or reference data in different formats. Volume 3 defines the [payload delivery requirements](volume-3-payload-bindings.html#payload-delivery), and the [draft DICOM and CDA examples](draft-native-payload-bindings.html) illustrate delivery for additional formats.

### 1:PXX.4.2 Use Cases

<p id="tPXX.4-3" class="tableTitle"><strong>Table 1:PXX.4-3 — Use Cases and Worked Examples</strong></p>

| Use case | What it demonstrates |
|----------|----------------------|
| [UC-1 — Cross-Border Epidemiological Study](#1pxx421-use-case-1-cross-border-epidemiological-study-using-ips) | Two-stage asynchronous Bulk FHIR processing, irreversible pseudonymization, staged release Provenance, and job cancellation. [Worked example](examples-bulk-fhir-cohort.html) |
| [UC-2 — Multimodal AI/ML Input Preparation](#uc-2) | Separate R4 clinical and lab data and R5 CT diagnostic reports in one asynchronous job, with synchronous worker tasks and recovery of a lost acceptance. [Worked example](examples-grouped-fhir-job.html) |
| [UC-3 — Clinical Pathology Order](#1pxx423-use-case-3-clinical-pathology-order-pseudonymous-care) | Synchronous reversible pseudonymization with a Manager-resolved DPV–ODRL policy, preserving the order’s link to the patient. [Worked example](examples-reversible-pathology.html) |
| [UC-4 — Cloud Decision Support](#1pxx424-use-case-4-ai-assisted-clinical-decision-support-cloud-deployment) | Synchronous reversible pseudonymization with a Requester-carried signed DPV–ODRL policy, versioned input references, and hospital-side mapping custody. [Worked example](examples-cloud-decision-support.html) |
| [UC-5 — Local Clinical Export](#1pxx425-use-case-5-de-identified-health-data-export-content-conformance) | Standalone de-identification of a FHIR document using a local policy, with Provenance and audit correlation. [Worked example](examples-standalone-export.html) |
{: .grid}

#### 1:PXX.4.2.1 Use Case 1: Cross-Border Epidemiological Study Using IPS+

A research consortium conducts a cross-border epidemiological study combining population-based cancer-registry data with selected clinical information originally collected for healthcare delivery. The study examines incidence, treatment patterns, comorbidities, outcomes, and survival across participating jurisdictions. In this use case, IPS+ means the International Patient Summary (IPS) together with the additional clinical and registry records authorized for the study. [International Patient Summary Implementation Guide](https://hl7.org/fhir/uv/ips/2.0.1/en/index.html)

##### 1:PXX.4.2.1.1 Cross-Border Epidemiological Study Use Case Description

Clinical data remain under primary-use governance when recorded or exchanged for care. Their reuse begins only after a secondary-use request has been assessed and an authorization context has been issued. The Data Access Coordinator (DAC) coordinates participating jurisdictions, resolves authorized source-data provision after upstream patient eligibility and opt-out filtering, and -- acting as the De-Identification Requester -- submits a DIS job to produce a cohort dataset transformed by pseudonymization and policy-specified record-level rules for subsequent delivery to a Secure Processing Environment (SPE).

The DAC submits an asynchronous de-identification job through ITI-x1 with the versioned data request authorization `DocumentReference`, the approved policy canonical and version, and a Bulk FHIR manifest (accompanied by SHA-256 content digests) that selects the prepared cohort. The Manager resolves that exact policy version from its trusted policy store and validates it against the authorization before accepting the job. It compiles a separate plan for each of the two assigned ruleSets.

The preliminary ruleSet pseudonymizes direct identifiers with irreversible, project-scoped pseudonyms within the authorized scope identified by `identity-linkage-scope`, using the same authorized scope and deployment-provisioned salt version to preserve linkage for matching source identifier pairs within the de-identified dataset. The advanced ruleSet applies policy-specified record-level transformations such as reducing birth dates to year precision. Small-cell handling and transformations requiring cohort statistics are outside DIS; any required dataset-level assessment or processing occurs outside this DIS workflow before release to the SPE.

Because DIS-IRREVERSIBLE is declared, the De-ID Manager does not retain identity tables or pseudonym indices after job completion. No DIS reverse-mapping service is maintained; this does not exclude identification through auxiliary information or reproduction using retained derivation secrets.

Each stage has one assigned ruleSet. The Manager dispatches the corresponding asynchronous de-identification task through ITI-x3 and polls the assigned De-Identifier through ITI-x7. The Manager validates the preliminary output before dispatching the advanced task with that validated input. It validates the final output, rechecks release authorization, and records staged release Provenance. The DAC retrieves the cohort and its evidence through ITI-x4, then forwards the cohort to the SPE outside the DIS exchange.

The [UC-1 Bulk FHIR cohort example](examples-bulk-fhir-cohort.html) shows both stages, release evidence, NDJSON delivery, and a job cancellation variant.

##### 1:PXX.4.2.1.2 Cross-Border Epidemiological Study Process Flow

<p><a href="dis-uc1-cross-border-study.png"><img src="dis-uc1-cross-border-study.png" alt="Cross-border epidemiological study process flow" width="784" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.4.2.1.2-1: Use Case 1 - Cross-Border Epidemiological Study Process Flow**

<a name="1pxx422-use-case-2-multimodal-aiml-method-development-hl7-fhir-input-preparation"></a>

<a name="uc-2"></a>

#### 1:PXX.4.2.2 Use Case 2: FHIR Input Preparation for Multimodal AI/ML

An AI/ML consortium prepares a lung cancer cohort for model development or validation. The approved data include clinical records, laboratory results, and CT diagnostic reports. DIS prepares these FHIR inputs for the cohort release. Native DICOM processing is outside the scope of this supplement. The [illustrative FHIR and DICOM extension](draft-native-payload-bindings.html#illustrative-mixed-fhir-and-dicom-job) shows how a future binding could add a separate native imaging payload set to the same job.

##### 1:PXX.4.2.2.1 AI/ML Method Development Use Case Description

The consortium holds a data permit represented by a versioned authorization `DocumentReference` identifying the approved cohort, inputs, purposes, policies, and linkage requirements. Acting as the De-Identification Requester, the DAC submits one asynchronous de-identification job through ITI-x1 with two FHIR payload sets. One set declares R4 and selects clinical records and laboratory results. The other declares R5 and selects a hosted [R5 DiagnosticReport](https://hl7.org/fhir/R5/diagnosticreport.html) with a CT finding. The DIS requests, responses, and evidence use R4 for both sets.

The Manager validates the permit and both approved policies before accepting the job and returning a polling URL. Each set uses one ruleSet. The R4 policy removes `Patient.name` and preserves links from the laboratory results to the output Patient. The R5 policy retains the CT finding and removes the patient reference because the permit authorizes independent analysis of the report. The job selects irreversible processing. A `setId` correlates each set with its task and result within the job.

The Manager dispatches a synchronous de-identification task through ITI-x3 for each set and validates both results. The job remains asynchronous at the Requester–Manager interface. If the acceptance response is lost, the DAC can recover the original polling URL using the same submission and the recovery header. After rechecking release authorization, the Manager makes both sets and their evidence available through ITI-x4. The DAC delivers the approved FHIR output to the SPE outside DIS.

The [UC-2 mixed-version FHIR example](examples-grouped-fhir-job.html) shows submission recovery, a task and policy for each payload version, and direct references to the hosted R5 report on input and release.

##### 1:PXX.4.2.2.2 AI/ML Method Development Process Flow

<p><a href="dis-uc2-ai-ml-development.png"><img src="dis-uc2-ai-ml-development.png" alt="Multimodal AI and ML FHIR input preparation process flow" width="784" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.4.2.2.2-1: Use Case 2 - FHIR Input Preparation for Multimodal AI/ML Process Flow**

#### 1:PXX.4.2.3 Use Case 3: Clinical Pathology Order (Pseudonymous Care)

A hospital EHR pseudonymizes patient context before sending a laboratory order to an external pathology lab. The lab operates under a pseudonymous-care model and processes orders referencing only the pseudonym.

##### 1:PXX.4.2.3.1 Clinical Pathology Order Use Case Description

Institutional policy prohibits the external lab from seeing direct patient identifiers. The EHR submits a synchronous de-identification job through ITI-x1 with care-context authorization, the canonical and version of a hospital-approved DPV–ODRL policy, and an inline manifest package selecting the `Patient` and `ServiceRequest`. The Manager resolves the declared policy version from its institutional policy store.

The Manager validates the authorization and policy, then dispatches a synchronous de-identification task through ITI-x3 with the compiled plan for one ruleSet. The De-Identifier assigns a scoped pseudonym and preserves the `ServiceRequest.subject` link to the pseudonymized `Patient`. Matching source identifier pairs yield the same pseudonym when the worker uses the same authorized scope, effective salt, and salt version. The EHR uses that consistency to correlate later lab results. The Manager returns the pseudonymized result package and evidence inline through ITI-x1.

The De-Identifier returns the generated lookup table to the Manager, which validates and retains the mapping before release. The EHR sends the pseudonymized order to the lab. When the result comes back with the pseudonym, the EHR uses an authorized, implementation-defined resolution interaction to associate it with the correct chart. The Manager provides only the resolution result needed for that association. The lab exchange and resolution occur outside DIS.

The [reversible pathology example](examples-reversible-pathology.html) illustrates the Manager-managed mapping and evidence flow.

##### 1:PXX.4.2.3.2 Clinical Pathology Order Process Flow

<p><a href="dis-uc3-clinical-pathology.png"><img src="dis-uc3-clinical-pathology.png" alt="Pseudonymous clinical pathology order process flow" width="784" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.4.2.3.2-1: Use Case 3 - Clinical Pathology Order Process Flow**

#### 1:PXX.4.2.4 Use Case 4: AI-Assisted Clinical Decision Support (Cloud Deployment)

A hospital EHR pseudonymizes patient data before transmitting to a cloud-hosted AI service for clinical decision support. The AI service operates outside the hospital trust boundary and receives only pseudonymized data.

##### 1:PXX.4.2.4.1 AI-Assisted Clinical Decision Support Use Case Description

A clinician triggers AI decision support for an active encounter. The EHR submits a synchronous de-identification job through ITI-x1 to the on-premise Manager with a requester-carried DPV–ODRL policy `DocumentReference`, its detached `Provenance` JWS signature, and its approved canonical and version. A versioned HTTPS manifest selects the `Patient` and the authorized linked clinical resources, such as `Observation` and `Encounter`. The Manager verifies the detached signature and the approved policy identity. The Manager dispatches a synchronous de-identification task through ITI-x3 to an on-premise De-Identifier. The output clinical references remain linked to the pseudonymized `Patient`.

The De-Identifier returns the output and evidence to the Manager. When it generates patient mappings, it also returns the protected `generatedLookupTable`. The Manager validates and retains the mappings before releasing the pseudonymized result and evidence to the EHR through ITI-x1. The EHR sends the pseudonymized clinical data to the cloud service outside DIS and receives recommendations referencing the pseudonym.

The EHR uses an authorized, implementation-defined interaction with the Manager's mapping service to associate the AI output with the correct patient chart. The Manager retains custody of the identity table and pseudonym index and returns only the resolution result needed for that association. This interaction is outside the transactions standardized by DIS.

The identity table, pseudonym index, and confidential salts remain inside the hospital trust boundary. The [UC-4 cloud decision support example](examples-cloud-decision-support.html) shows the signed policy, the versioned manifest, and the hospital-side mapping and evidence flow.

##### 1:PXX.4.2.4.2 AI-Assisted Clinical Decision Support Process Flow

<p><a href="dis-uc4-cloud-decision-support.png"><img src="dis-uc4-cloud-decision-support.png" alt="Cloud-based clinical decision support process flow" width="784" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.4.2.4.2-1: Use Case 4 - AI-Assisted Clinical Decision Support Process Flow**

#### 1:PXX.4.2.5 Use Case 5: De-Identified Health Data Export (Content Conformance)

An authorized clinician exports a de-identified HL7 FHIR document from a clinical workstation. The Integrated De-ID Manager/De-Identifier operates standalone without DIS external transactions, producing output that satisfies the approved policy and the FHIR payload and evidence requirements.

##### 1:PXX.4.2.5.1 De-Identified Health Data Export Use Case Description

A clinician initiates export of a clinical document (for example, a discharge summary for patient-mediated sharing or a document for external referral). The clinical workstation hosts an Integrated De-ID Manager/De-Identifier operating standalone. The Integrated actor maps the clinician's local authorization (role and declared purpose) to a locally configured de-identification policy. No external data permit or policy acquisition is needed -- the policy is pre-configured by institutional administration and identified by a local URI.

The Integrated De-ID Manager/De-Identifier validates the policy, compiles a plan for one ruleSet, and executes it locally. It validates the de-identified document Bundle and its references and checks the Provenance before writing the output to the export destination. It emits an ATNA audit record containing the policy identifier, ruleSet, outcome, and audit correlation.

This use case demonstrates standalone content conformance. The Integrated actor validates the policy, applies the execution plan, and produces output and evidence that satisfy the FHIR payload and evidence requirements. Invocation and export occur locally.

The [standalone clinical export example](examples-standalone-export.html) illustrates the local policy, exported document, and Provenance. The [Data Recipient and push delivery proposal](issues.html#data-recipient-and-push-delivery) is an open issue.

##### 1:PXX.4.2.5.2 De-Identified Health Data Export Process Flow

<p><a href="dis-uc5-local-export.png"><img src="dis-uc5-local-export.png" alt="Standalone de-identified health data export process flow" width="721" style="max-width: 100%; height: auto;" /></a></p>

**Figure 1:PXX.4.2.5.2-1: Use Case 5 - De-Identified Health Data Export Process Flow**

<a name="security-considerations"> </a>

## 1:PXX.5 DIS Security Considerations

See ITI TF-2: [Appendix Z.8 "Mobile Security Considerations"](https://profiles.ihe.net/ITI/TF/Volume2/ch-Z.html#z.8-mobile-security-considerations).

DIS processes health data that is identifiable at input and de-identified at output. The security architecture addresses threats arising during the transformation workflow.

In this profile, a **trust boundary** is the set of systems, processes, and storage under a single administrative authority's security control, within which data can move without crossing an external interface. Two actors share a trust boundary when they operate under the same administrative authority and enforce equivalent security policies; they are in separate trust boundaries when different administrative authorities control them or when they are connected only through external network interfaces. Trust boundary determination is a deployment decision.

### 1:PXX.5.1 Actor Grouping and Transport Security

The [required actor grouping table](#required-groupings) identifies the ATNA role for each DIS actor. Implementations SHALL use mutually authenticated TLS 1.2 or later for all DIS transactions. Apply [ATNA Authenticate Node](https://profiles.ihe.net/ITI/TF/Volume2/ITI-19.html) for peer authentication and the DIS transaction rules for action and data authorization.

### 1:PXX.5.2 Authorization

The [required actor grouping table](#required-groupings) defines the IUA roles for external DIS transactions. Mutual TLS provides peer authentication. IUA governs access to the transaction, and DIS applies the data grant and work item authorization. The De-ID Manager or Integrated De-ID Manager/De-Identifier SHALL verify that the Requester is authorized under the submitted data request authorization before accepting a job. The [shared transaction authorization rules](volume-2.html#transaction-authorization) apply to submission, recovery, polling, cancellation, and result release.

### 1:PXX.5.3 Policy Integrity

The De-ID Manager or Integrated De-ID Manager/De-Identifier SHALL verify authorization consistency, integrity, content conformance, and currency of the policy for every payload set before accepting an asynchronous job or starting synchronous execution. The Manager SHALL apply the [deployment signature requirements](volume-3-contract-rules.html#document-signatures) to the authorization and policy `DocumentReference` artifacts and their detached `Provenance` signatures (JWS), and establish trust in the exact approved policy revision in both policy delivery modes. Authorization consistency means the declared policy URL and version match the approval. When the Requester delivers inline policy content, the Manager SHALL verify that the detached `Provenance` signature (or deployment-verified policy integrity check) cryptographically binds the exact policy rules to the approved version. Policies that fail any validation point SHALL be rejected.

### 1:PXX.5.4 Reversibility Material Custody

The De-ID Manager is the persistent custodian of Manager-managed identity mappings and reversibility records (identity table and pseudonym index). A Requester may retain its own supplied lookup table. When reversible mode is selected without a supplied lookup table, the Manager SHALL persist the records needed for the selected method. For AES-FF1 this is the protected reversal context defined by the [AES-FF1 binding](draft-encryption-based-pseudonymization.html). With a supplied table, the Requester may retain its authoritative copy and Manager persistence is not required. When irreversible mode is selected, the Manager SHALL NOT retain mapping records after job completion. De-Identifiers SHALL NOT persist mappings. Manager-managed records SHALL NOT be exported as complete tables; only task-scoped entries may be shared for authorized execution. Supplied lookup tables and task-scoped entries SHALL NOT appear in recipient-facing output, evidence, logs or errors. Missing-entry errors SHALL NOT disclose the source identifier. All temporary copies SHALL be deleted at job/task termination, respectively, unless Manager retention is explicitly authorized.

Salts for patient identifier hashing SHALL remain within the authorized De-Identifier deployment and SHALL be protected as transformation material. Deployment-managed salts follow the authorized scope lifecycle. The Manager and De-Identifier MAY operate in separate trust boundaries. Confidential salts SHALL be excluded from recipient output, evidence and logs.

Implementations deploying DIS-REVERSIBLE (Reversible Pseudonymization) SHALL implement access controls, encryption at rest, and audit logging for all reversibility material. The De-ID Manager SHALL enforce access controls preventing unauthorized access to reversibility material even by other DIS actors. Authorized task-scoped mapping access is limited to the assigned transformation.

Date-shift reference dates, offsets, and other protected transformation parameters SHALL NOT be disclosed to data recipients or included in recipient-facing output, evidence, or logs. A De-Identifier SHALL retain them only for task execution and delete them at task termination. Any return to the Manager for authorized retention and reuse SHALL follow an explicit capability contract and use a protected channel. Such retention SHALL be consistent with the authorized policy and declared reversibility mode.

### 1:PXX.5.5 Trust Isolation Between Stages

When the De-ID Manager compiles a staged execution plan, each De-Identifier receives only the execution plan for its assigned ruleSet(s) within a given stage. A De-Identifier performing the advanced stage (quasi-identifier rounding, removal) does not have access to the preliminary stage's pseudonym-to-identity mappings. This stage-scoped dispatch limits each De-Identifier to its assigned transformations and necessary linking material. A De-Identifier applying pseudonyms can observe the source-to-output associations during its task; staging does not prevent their exposure if that worker is compromised during execution.

The Integrated De-ID Manager/De-Identifier executes all ruleSets within a single actor. Inter-stage trust isolation through separate De-Identifiers is not available in this deployment model. Implementations requiring defense-in-depth through stage-level trust boundaries SHALL use the separate De-ID Manager and De-Identifier actors.

### 1:PXX.5.6 Audit Logging

DIS actors SHALL record ATNA audit events according to the transaction-specific requirements in Volume 2. Only ordinary in-progress ITI-x7 polling may be logged at a reduced frequency under that transaction's rules. Every completed de-identification task produces evidence containing an audit correlation identifier linking the de-identification event to the ATNA audit trail. Implementations SHOULD use IHE Basic Audit Log Patterns (BALP) for structured audit events.

### 1:PXX.5.7 Cryptographic Trust Anchoring and Verifiable Evidence

Point-to-point transport security (such as mTLS via ATNA) and token-based authorization (IUA) secure individual network hops within the provider's infrastructure. To achieve end-to-end verifiability across organizational or dataspace boundaries, implementations SHOULD establish a persistent cryptographic chain of custody:

1. **Participant Identity and Internal Key Isolation:** Organizations participating in dataspace governance SHOULD be identified externally using a single persistent legal-entity identifier (such as a W3C DID or certificate rooted in a federated trust framework). Internally, the Data Provider's Control Plane (grant issuance), governance authority (policy approval), and DIS Data Plane (De-ID Manager `Provenance` attestation) SHOULD use isolated cryptographic signing keys — for example, separate verification methods within the organization's DID document or distinct internal workload identities (such as SPIFFE or OIDC) — so that compromise of a data-plane component cannot forge governance approvals or external agreements.
2. **Authorization and Policy Integrity:** The Data Request Authorization and de-identification policy `DocumentReference` artifacts SHOULD be accompanied by detached cryptographic digital signatures (`Provenance.signature` using JWS / `application/jose`), verifiable against the issuing authority or assigner identity, ensuring that permitted purposes, recipient bindings, and approved policy canonicals and rules have not been altered.
3. **Payload Digests:** Input and output manifests SHOULD carry content-addressable SHA-256 digests (`spdx:checksum`) for all referenced bulk data files, guaranteeing that the exact files authorized and transformed correspond to those delivered.
4. **Verifiable Provenance Attestation:** The De-ID Manager SHOULD digitally sign the generated FHIR `Provenance` resource (`Provenance.signature` using JWS / `application/jose`). This produces a non-repudiable attestation cryptographically binding the input digests, the compiled policy rules, the transformation execution details, and the resulting output digests.
5. **Cross-Boundary Audit Lineage:** In accordance with IHE BALP, audit events generated during job execution SHOULD conform to [DIS Job Transaction AuditEvent](StructureDefinition-DIS-JobAuditEvent.html) and include the dataspace `agreementId` and associated transfer identifiers within `AuditEvent.entity`, establishing an unbroken forensic trail from external contract negotiation through internal de-identification to final data egress.

**Pre-Egress vs. Post-Egress Enforcement Boundary.** Machine-readable ODRL agreements and FHIR authorization artifacts express governance rules rather than enforcing them directly. DIS provides fail-closed, default-deny technical enforcement strictly at the **pre-egress boundary** within the Data Provider's sovereign domain — withholding job output whenever authorization, policy integrity, or transformation validation fails. Once de-identified output leaves the provider's boundary, downstream post-egress usage obligations (such as purpose limitation, non-redistribution, prohibition of re-identification, or timed deletion) cannot be technically enforced by DIS or ODRL alone and rely on recipient-side technical containment (such as Secure Processing Environments or confidential computing), contractual controls, and cross-boundary BALP audit lineage.

<a name="other-grouping"> </a>

## 1:PXX.6 DIS Cross-Profile Considerations

### 1:PXX.6.1 IHE IUA - Internet User Authorization

The [required actor grouping table](#required-groupings) assigns the IUA roles. [ITI-72](https://profiles.ihe.net/ITI/IUA/) defines token presentation and validation. Volume 2 specifies the [authorization checks and response codes](volume-2.html#transaction-authorization) for external DIS transactions.

### 1:PXX.6.2 IHE ATNA / BALP - Audit Trail and Node Authentication / Basic Audit Log Patterns

All DIS actors group with ATNA for transport security and audit logging. Implementations SHOULD use BALP for structured, HL7 FHIR-based audit event representation via [DIS Job Transaction AuditEvent](StructureDefinition-DIS-JobAuditEvent.html) (ITI-x1, ITI-x4) and [DIS Task Transaction AuditEvent](StructureDefinition-DIS-TaskAuditEvent.html) (ITI-x3, ITI-x7). The audit correlation identifier in DIS de-identification evidence links de-identification events to the broader ATNA audit trail, enabling end-to-end traceability from authorization through de-identification to output delivery.

### 1:PXX.6.3 IHE MHD - Mobile Access to Health Documents

When de-identified output is delivered to a document sharing infrastructure, the De-Identification Requester (or a downstream consumer) MAY group with MHD Document Source to publish de-identified documents. MHD provides an HL7 FHIR-native document sharing transport that complements the DIS de-identification workflow.

### 1:PXX.6.4 SMART on FHIR Backend Services

SMART Backend Services provides the OAuth 2.0 client credentials flow used for system-to-system authorization in automated DIS workflows. This is the recommended authorization pattern for server-to-server interactions where no end-user is present (for example, asynchronous cohort de-identification jobs submitted by a Data Access Coordinator).

### 1:PXX.6.5 External Data Governance and Dataspace Ecosystems

DIS consumes data request authorizations but does not standardize the external governance processes that produce them. The data request authorization presented in ITI-x1 is evidence that an authorized governance process approved a data request — including what data is needed, the purpose, and the de-identification policy to be applied.

In real-world federated deployments, this authorization may originate from:
- Regional health dataspace governance (such as an EHDS Health Data Access Body issuing a data permit);
- National health information networks (such as TEFCA Qualified Health Information Networks or HIPAA Business Associate frameworks);
- Institutional review boards (IRBs) or bilateral data use agreements (DUAs).

**Scope and Future Work:** DIS provides the technical hooks (ODRL Agreements, DPV categories, and DCAT-3 distributions) to interoperate with these ecosystems. However, formal regional profiles, legal compliance matrices, and specialized terminology concept maps (e.g., mapping to HealthDCAT-AP or HIPAA Safe Harbor rule sets) are outside the scope of this baseline version of DIS and are deferred to future approved work items or regional implementation guides.

### 1:PXX.6.6 Dataspace Protocol (DSP) and Data Plane Connectors

The De-Identification Requester frequently groups with the Data Plane component of a Dataspace Connector (such as an Eclipse Dataspace Connector [EDC] or other Dataspace Protocol [DSP] implementation). During DSP contract negotiation, the Data Provider's Control Plane and governance authority evaluate analytical utility against recipient usage controls (such as Secure Processing Environment containment) and lock an exact, versioned de-identification policy into the resulting agreement. When the Control Plane later receives an authorized `TransferRequestMessage`, the connector performs any required upstream patient consent or opt-out filtering to assemble the eligible target manifest and initiates an ITI-x1 job, correlating the external DSP `agreementId` as an opaque reference identifier alongside the internal DIS Data Request Authorization `DocumentReference` rather than modeling a full DSP `ContractAgreement` inside DIS. Once ITI-x4 polling or synchronous ITI-x1 completes, the connector serves the verified, de-identified payload and signed `Provenance` attestation to the Consumer via HTTP-PULL (Endpoint Data Reference) or HTTP-PUSH.

### 1:PXX.6.7 W3C DCAT-3 Dataset and Distribution Descriptors

DIS aligns its bulk data manifest and payload descriptors with W3C DCAT-3 `dcat:Distribution` concepts. This ensures seamless interoperability with data catalogs and federated discovery portals: the dataset discovery metadata in a DCAT catalog directly informs the distribution formats and content integrity digests processed and returned by DIS.

### 1:PXX.6.8 IHE PCF, FHIR Consent, and FHIR R5 Permission

DIS enforces approved, study-level or transfer-level de-identification policies within the Data Provider's sovereign boundary and complements patient-level and server-level FHIR access-control specifications:

- **Upstream Patient Consent and Opt-Out Filtering (IHE PCF / FHIR `Consent`):** Patient-level consent directives and secondary-use opt-outs (managed via HL7 FHIR `Consent`, IHE Privacy Consent on FHIR [PCF], or jurisdictional opt-out registries) are evaluated prior to ITI-x1 job submission. The De-Identification Requester excludes opted-out or ineligible subjects when assembling the source manifest so that DIS operates deterministically on an already eligible cohort.
- **Cross-Release ODRL Artifact Envelope (`DocumentReference` + `Provenance`):** To preserve interoperability across HL7 FHIR R4, R5, and R6 without depending on low-maturity or non-core resources, DIS carries its canonical ODRL 2.2 Authorization, Policy, and Execution Plan documents inside HL7 FHIR `DocumentReference` resources paired with detached `Provenance` cryptographic signatures (JWS).
- **Optional FHIR R5+ `Permission` Projection:** In deployments whose downstream FHIR R5+ repositories enforce resource-level attribute-based access control (ABAC) using HL7 FHIR `Permission`, the approved DIS Data Request Authorization `DocumentReference` (and its detached `Provenance` signature) may be referenced via `Permission.justification.evidence` or projected into local `Permission` rules without coupling the DIS HL7 FHIR R4 protocol binding to R5-only resources.

