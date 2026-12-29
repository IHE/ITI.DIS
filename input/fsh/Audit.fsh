// DIS BALP-Aligned AuditEvent Profiles and Terminology

Alias: $DISAuditEventSubtype = https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-audit-event-subtype
Alias: $DISAuditEntityType = https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-audit-entity-type

// ── Audit CodeSystems & ValueSets ───────────────────────────────────────────

CodeSystem: DisAuditEventSubtype
Id: dis-audit-event-subtype
Title: "DIS Audit Event Subtype"
Description: "Transaction and action subtypes distinguishing DIS submission, recovery, polling, and cancellation events in BALP-aligned AuditEvent records."
* ^url = "https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-audit-event-subtype"
* ^status = #active
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #iti-x1-submit-job "ITI-x1 Submit De-Identification Job"
* #iti-x1-recover-job "ITI-x1 Recover De-Identification Job Submission"
* #iti-x3-submit-task "ITI-x3 Submit De-Identification Task"
* #iti-x3-recover-task "ITI-x3 Recover De-Identification Task Submission"
* #iti-x4-poll-job "ITI-x4 Poll or Retrieve Job Output"
* #iti-x4-cancel-job "ITI-x4 Cancel Asynchronous Job"
* #iti-x7-poll-task "ITI-x7 Poll or Retrieve Task Output"
* #iti-x7-cancel-task "ITI-x7 Cancel Asynchronous Task"

ValueSet: DisJobAuditSubtypeVS
Id: dis-job-audit-subtype-vs
Title: "DIS Job Transaction Audit Subtype Value Set"
Description: "DIS audit subtypes applicable to ITI-x1 and ITI-x4 job transactions."
* ^url = "https://profiles.ihe.net/ITI/DIS/ValueSet/dis-job-audit-subtype-vs"
* ^status = #active
* ^experimental = false
* $DISAuditEventSubtype#iti-x1-submit-job
* $DISAuditEventSubtype#iti-x1-recover-job
* $DISAuditEventSubtype#iti-x4-poll-job
* $DISAuditEventSubtype#iti-x4-cancel-job

ValueSet: DisTaskAuditSubtypeVS
Id: dis-task-audit-subtype-vs
Title: "DIS Task Transaction Audit Subtype Value Set"
Description: "DIS audit subtypes applicable to ITI-x3 and ITI-x7 task transactions."
* ^url = "https://profiles.ihe.net/ITI/DIS/ValueSet/dis-task-audit-subtype-vs"
* ^status = #active
* ^experimental = false
* $DISAuditEventSubtype#iti-x3-submit-task
* $DISAuditEventSubtype#iti-x3-recover-task
* $DISAuditEventSubtype#iti-x7-poll-task
* $DISAuditEventSubtype#iti-x7-cancel-task

CodeSystem: DisAuditEntityType
Id: dis-audit-entity-type
Title: "DIS Audit Entity Type"
Description: "Entity type codes extending AuditEvent.entity.type for DIS-specific correlation, policy, target, execution plan, and dataspace lineage metadata, following the IHE BALP BasicAuditEntityType pattern."
* ^url = "https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-audit-entity-type"
* ^status = #active
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #audit-correlation "DIS Audit Correlation Identifier"
* #policy "DIS De-Identification Policy or Authorization"
* #processing-target "DIS Processing Target Set"
* #execution-plan "DIS Execution Plan"
* #dataspace-agreement "Dataspace Agreement Identifier"
* #dataspace-transfer "Dataspace Transfer Identifier"

// ── Shared BALP-Aligned AuditEvent Rules ────────────────────────────────────

RuleSet: DISAuditEventBase
* modifierExtension 0..0
* type 1..1
* type = http://terminology.hl7.org/CodeSystem/audit-event-type#rest
* subtype ^slicing.discriminator.type = #value
* subtype ^slicing.discriminator.path = "system"
* subtype ^slicing.rules = #open
* subtype 1..*
* subtype contains
    disTransaction 1..1 and
    fhirInteraction 0..1 MS
* subtype[disTransaction].system = "https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-audit-event-subtype" (exactly)
* subtype[disTransaction].code 1..1
* subtype[fhirInteraction] ^short = "FHIR RESTful interaction code (e.g., operation, read, delete)"
* subtype[fhirInteraction].system = "http://hl7.org/fhir/restful-interaction" (exactly)
* subtype[fhirInteraction].code 1..1
* action 1..1
* recorded 1..1
* outcome 1..1
* outcomeDesc MS
* purposeOfEvent MS
* source 1..1
* source.observer 1..1
* source.type MS
* agent ^slicing.discriminator.type = #pattern
* agent ^slicing.discriminator.path = "type"
* agent ^slicing.rules = #open
* agent 2..*
* entity ^slicing.discriminator.type = #pattern
* entity ^slicing.discriminator.path = "type"
* entity ^slicing.rules = #open
* entity 1..*

// ── DIS Job Transaction AuditEvent (ITI-x1 / ITI-x4) ────────────────────────

Profile: DISJobAuditEvent
Parent: AuditEvent
Id: DIS-JobAuditEvent
Title: "DIS Job Transaction AuditEvent"
Description: """
BALP-aligned FHIR R4 AuditEvent profile for DIS job transactions (ITI-x1 Submit/Recover De-Identification Job and ITI-x4 Poll/Cancel Job Output) recorded by the De-Identification Requester, De-ID Manager, or externally invoked Integrated De-ID Manager/De-Identifier.
Supports success, rejection, denial, and failure outcomes, links to DIS-Evidence via the opaque auditCorrelation entity, and carries optional upstream dataspace agreementId and transfer identifiers per Volume 1 Section 1:PXX.5.7 Item 5 and Volume 2 Section 2:3.x1.6.1.
Audit entries SHALL exclude raw access tokens, signed access URLs, source payload bodies, confidential salts, and lookup contents.
"""
* ^url = "https://profiles.ihe.net/ITI/DIS/StructureDefinition/DIS-JobAuditEvent"
* ^status = #draft
* ^experimental = false
* insert DISAuditEventBase
* subtype[disTransaction] from DisJobAuditSubtypeVS (required)
* subtype[disTransaction] ^short = "DIS job transaction subtype (submit, recover, poll, or cancel)"

* agent contains
    requester 1..1 and
    manager 1..1 and
    oauthClient 0..1 MS
* agent[requester] ^short = "De-Identification Requester"
* agent[requester].type 1..1
* agent[requester].type = DCM#110153
* agent[requester].who 1..1
* agent[requester].network 1..1
* agent[requester].media 0..0
* agent[manager] ^short = "De-ID Manager or Integrated De-ID Manager/De-Identifier"
* agent[manager].type 1..1
* agent[manager].type = DCM#110152
* agent[manager].who 1..1
* agent[manager].network 1..1
* agent[manager].media 0..0
* agent[oauthClient] ^short = "IUA/OAuth client application identifier (never raw bearer token)"
* agent[oauthClient].type 1..1
* agent[oauthClient].type = DCM#110150
* agent[oauthClient].who 1..1
* agent[oauthClient].who.identifier 1..1
* agent[oauthClient].who.identifier.value 1..1
* agent[oauthClient].media 0..0

* entity contains
    auditCorrelation 1..1 MS and
    workItem 0..1 MS and
    policy 0..* MS and
    processingTarget 0..* MS and
    dataspaceAgreement 0..1 MS and
    dataspaceTransfer 0..1 MS and
    transaction 0..1 MS

* entity[auditCorrelation] ^short = "Opaque audit correlation identifier linking to DIS-Evidence"
* entity[auditCorrelation].type 1..1
* entity[auditCorrelation].type = $DISAuditEntityType#audit-correlation
* entity[auditCorrelation].what 1..1
* entity[auditCorrelation].what.identifier 1..1
* entity[auditCorrelation].what.identifier.system 1..1
* entity[auditCorrelation].what.identifier.value 1..1

* entity[workItem] ^short = "Opaque DIS job identifier (Task.identifier)"
* entity[workItem].type 1..1
* entity[workItem].type = http://terminology.hl7.org/CodeSystem/audit-entity-type#2
* entity[workItem].role 1..1
* entity[workItem].role = http://terminology.hl7.org/CodeSystem/object-role#20
* entity[workItem].what 1..1

* entity[policy] ^short = "Approved de-identification policy canonical URL|version or authorization reference"
* entity[policy].type 1..1
* entity[policy].type = $DISAuditEntityType#policy
* entity[policy].role 1..1
* entity[policy].role = http://terminology.hl7.org/CodeSystem/object-role#13
* entity[policy].what 1..1

* entity[processingTarget] ^short = "Non-sensitive processing target set identifier (SHALL exclude signed URLs and payload bodies)"
* entity[processingTarget].type 1..1
* entity[processingTarget].type = $DISAuditEntityType#processing-target
* entity[processingTarget].role 1..1
* entity[processingTarget].role = http://terminology.hl7.org/CodeSystem/object-role#4
* entity[processingTarget].what 1..1

* entity[dataspaceAgreement] ^short = "Upstream dataspace agreementId or ODRL Agreement uid (Volume 1 Section 1:PXX.5.7 Item 5)"
* entity[dataspaceAgreement].type 1..1
* entity[dataspaceAgreement].type = $DISAuditEntityType#dataspace-agreement
* entity[dataspaceAgreement].role 1..1
* entity[dataspaceAgreement].role = http://terminology.hl7.org/CodeSystem/object-role#13
* entity[dataspaceAgreement].what 1..1
* entity[dataspaceAgreement].what.identifier 1..1
* entity[dataspaceAgreement].what.identifier.system 1..1
* entity[dataspaceAgreement].what.identifier.system = "urn:ietf:rfc:3986" (exactly)
* entity[dataspaceAgreement].what.identifier.value 1..1
* entity[dataspaceAgreement].what.identifier.value obeys dis-absolute-iri

* entity[dataspaceTransfer] ^short = "Associated external dataspace transfer process identifier (Volume 1 Section 1:PXX.5.7 Item 5)"
* entity[dataspaceTransfer].type 1..1
* entity[dataspaceTransfer].type = $DISAuditEntityType#dataspace-transfer
* entity[dataspaceTransfer].role 1..1
* entity[dataspaceTransfer].role = http://terminology.hl7.org/CodeSystem/object-role#20
* entity[dataspaceTransfer].what 1..1
* entity[dataspaceTransfer].what.identifier 1..1
* entity[dataspaceTransfer].what.identifier.value 1..1

* entity[transaction] ^short = "HTTP X-Request-Id transport correlation (IHE BALP BasicAuditEntityType)"
* entity[transaction].type 1..1
* entity[transaction].type = $BasicAuditEntityType#XrequestId
* entity[transaction].what 1..1
* entity[transaction].what.identifier 1..1
* entity[transaction].what.identifier.value 1..1

// ── DIS Task Transaction AuditEvent (ITI-x3 / ITI-x7) ───────────────────────

Profile: DISTaskAuditEvent
Parent: AuditEvent
Id: DIS-TaskAuditEvent
Title: "DIS Task Transaction AuditEvent"
Description: """
BALP-aligned FHIR R4 AuditEvent profile for DIS task transactions (ITI-x3 Submit/Recover De-Identification Task and ITI-x7 Poll/Cancel Task Output) recorded by the De-ID Manager or De-Identifier.
Records the Manager, De-Identifier, opaque audit correlation, task identifier, and execution plan details (ruleSetId, optional stageId, payloadBinding, payloadVersion) per Volume 2 Section 2:3.x3.6.1 and Section 2:3.x7.6.1.
Intentionally excludes job-level authorization and dataspace agreement entities, as well as confidential salts and lookup table contents.
"""
* ^url = "https://profiles.ihe.net/ITI/DIS/StructureDefinition/DIS-TaskAuditEvent"
* ^status = #draft
* ^experimental = false
* insert DISAuditEventBase
* subtype[disTransaction] from DisTaskAuditSubtypeVS (required)
* subtype[disTransaction] ^short = "DIS task transaction subtype (submit, recover, poll, or cancel)"

* agent contains
    manager 1..1 and
    deIdentifier 1..1 and
    oauthClient 0..1 MS
* agent[manager] ^short = "De-ID Manager"
* agent[manager].type 1..1
* agent[manager].type = DCM#110153
* agent[manager].who 1..1
* agent[manager].network 1..1
* agent[manager].media 0..0
* agent[deIdentifier] ^short = "De-Identifier"
* agent[deIdentifier].type 1..1
* agent[deIdentifier].type = DCM#110152
* agent[deIdentifier].who 1..1
* agent[deIdentifier].network 1..1
* agent[deIdentifier].media 0..0
* agent[oauthClient] ^short = "IUA/OAuth client application identifier (never raw bearer token)"
* agent[oauthClient].type 1..1
* agent[oauthClient].type = DCM#110150
* agent[oauthClient].who 1..1
* agent[oauthClient].who.identifier 1..1
* agent[oauthClient].who.identifier.value 1..1
* agent[oauthClient].media 0..0

* entity contains
    auditCorrelation 1..1 MS and
    workItem 0..1 MS and
    executionPlan 0..1 MS and
    transaction 0..1 MS

* entity[auditCorrelation] ^short = "Opaque audit correlation identifier linking to DIS-Evidence"
* entity[auditCorrelation].type 1..1
* entity[auditCorrelation].type = $DISAuditEntityType#audit-correlation
* entity[auditCorrelation].what 1..1
* entity[auditCorrelation].what.identifier 1..1
* entity[auditCorrelation].what.identifier.system 1..1
* entity[auditCorrelation].what.identifier.value 1..1

* entity[workItem] ^short = "Opaque DIS task assignment identifier (Task.identifier)"
* entity[workItem].type 1..1
* entity[workItem].type = http://terminology.hl7.org/CodeSystem/audit-entity-type#2
* entity[workItem].role 1..1
* entity[workItem].role = http://terminology.hl7.org/CodeSystem/object-role#20
* entity[workItem].what 1..1

* entity[executionPlan] ^short = "Compiled execution plan reference and ruleSet/stage/payload metadata"
* entity[executionPlan].type 1..1
* entity[executionPlan].type = $DISAuditEntityType#execution-plan
* entity[executionPlan].role 1..1
* entity[executionPlan].role = http://terminology.hl7.org/CodeSystem/object-role#13
* entity[executionPlan].what 1..1
* entity[executionPlan].detail ^slicing.discriminator.type = #value
* entity[executionPlan].detail ^slicing.discriminator.path = "type"
* entity[executionPlan].detail ^slicing.rules = #open
* entity[executionPlan].detail contains
    ruleSetId 0..1 MS and
    stageId 0..1 MS and
    payloadBinding 0..1 MS and
    payloadVersion 0..1 MS
* entity[executionPlan].detail[ruleSetId].type = "ruleSetId" (exactly)
* entity[executionPlan].detail[ruleSetId].value[x] only string
* entity[executionPlan].detail[stageId].type = "stageId" (exactly)
* entity[executionPlan].detail[stageId].value[x] only string
* entity[executionPlan].detail[payloadBinding].type = "payloadBinding" (exactly)
* entity[executionPlan].detail[payloadBinding].value[x] only string
* entity[executionPlan].detail[payloadVersion].type = "payloadVersion" (exactly)
* entity[executionPlan].detail[payloadVersion].value[x] only string

* entity[transaction] ^short = "HTTP X-Request-Id transport correlation (IHE BALP BasicAuditEntityType)"
* entity[transaction].type 1..1
* entity[transaction].type = $BasicAuditEntityType#XrequestId
* entity[transaction].what 1..1
* entity[transaction].what.identifier 1..1
* entity[transaction].what.identifier.value 1..1
