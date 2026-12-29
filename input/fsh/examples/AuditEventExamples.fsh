// BALP-Aligned AuditEvent Worked Examples

Instance: dis-audit-uc1-iti-x1-manager
InstanceOf: DISJobAuditEvent
Usage: #example
Title: "UC-1 ITI-x1 Job Submission AuditEvent (Manager, with Dataspace Lineage)"
Description: "Manager-side BALP-aligned AuditEvent for UC-1 bulk cohort job submission (ITI-x1), correlating the opaque audit correlation ID, job identifier, policy version, target set, and upstream dataspace agreementId and transfer identifier."
* type = http://terminology.hl7.org/CodeSystem/audit-event-type#rest "Restful Operation"
* subtype[disTransaction] = $DISAuditEventSubtype#iti-x1-submit-job "ITI-x1 Submit De-Identification Job"
* subtype[fhirInteraction] = http://hl7.org/fhir/restful-interaction#operation "operation"
* action = #E
* recorded = "2026-11-06T02:58:12Z"
* outcome = #0
* outcomeDesc = "Asynchronous bulk de-identification job accepted (HTTP 202)."
* source.site = "dis-manager.hospital.example.org"
* source.observer.identifier.system = "https://dis.example.org/identifiers/manager"
* source.observer.identifier.value = "example-de-id-manager"
* source.observer.display = "Example De-ID Manager"
* source.type = http://terminology.hl7.org/CodeSystem/security-source-type#4 "Application Server"
* agent[requester].type = DCM#110153 "Source Role ID"
* agent[requester].who.identifier.system = "urn:ietf:rfc:3986"
* agent[requester].who.identifier.value = "https://hospital.example.org/systems/dataspace-connector"
* agent[requester].who.display = "Provider Dataspace Connector (De-Identification Requester)"
* agent[requester].requestor = true
* agent[requester].network.address = "https://connector.hospital.example.org"
* agent[requester].network.type = #5
* agent[manager].type = DCM#110152 "Destination Role ID"
* agent[manager].who.identifier.system = "https://dis.example.org/identifiers/manager"
* agent[manager].who.identifier.value = "example-de-id-manager"
* agent[manager].who.display = "Example De-ID Manager"
* agent[manager].requestor = false
* agent[manager].network.address = "https://dis-manager.hospital.example.org/fhir/$submit-dis-job"
* agent[manager].network.type = #5
* agent[oauthClient].type = DCM#110150 "Application"
* agent[oauthClient].who.identifier.system = "https://auth.hospital.example.org/iua/clients"
* agent[oauthClient].who.identifier.value = "provider-dataspace-connector-01"
* agent[oauthClient].requestor = false
* entity[auditCorrelation].type = $DISAuditEntityType#audit-correlation "DIS Audit Correlation Identifier"
* entity[auditCorrelation].what.identifier.system = "https://dis.example.org/identifiers/audit"
* entity[auditCorrelation].what.identifier.value = "example-uc1-advanced-task"
* entity[workItem].type = http://terminology.hl7.org/CodeSystem/audit-entity-type#2 "System Object"
* entity[workItem].role = http://terminology.hl7.org/CodeSystem/object-role#20 "Job"
* entity[workItem].what.identifier.system = "https://requester.example.org/dis/job-identifiers"
* entity[workItem].what.identifier.value = "uc1-bulk-cohort-job"
* entity[policy].type = $DISAuditEntityType#policy "DIS De-Identification Policy or Authorization"
* entity[policy].role = http://terminology.hl7.org/CodeSystem/object-role#13 "Security Resource"
* entity[policy].what.identifier.system = "urn:ietf:rfc:3986"
* entity[policy].what.identifier.value = "https://governance.example.org/policies/uc1-bulk-cohort|1.0"
* entity[processingTarget].type = $DISAuditEntityType#processing-target "DIS Processing Target Set"
* entity[processingTarget].role = http://terminology.hl7.org/CodeSystem/object-role#4 "Domain Resource"
* entity[processingTarget].what.identifier.system = "https://requester.example.org/dis/payload-sets"
* entity[processingTarget].what.identifier.value = "cohort-r4"
* entity[dataspaceAgreement].type = $DISAuditEntityType#dataspace-agreement "Dataspace Agreement Identifier"
* entity[dataspaceAgreement].role = http://terminology.hl7.org/CodeSystem/object-role#13 "Security Resource"
* entity[dataspaceAgreement].what.identifier.system = "urn:ietf:rfc:3986"
* entity[dataspaceAgreement].what.identifier.value = "urn:uuid:3c8b2b10-5c74-4e8a-9b3f-9a21f4b0c112"
* entity[dataspaceTransfer].type = $DISAuditEntityType#dataspace-transfer "Dataspace Transfer Identifier"
* entity[dataspaceTransfer].role = http://terminology.hl7.org/CodeSystem/object-role#20 "Job"
* entity[dataspaceTransfer].what.identifier.system = "urn:ietf:rfc:3986"
* entity[dataspaceTransfer].what.identifier.value = "urn:uuid:7e41d9a2-1f3b-4c60-8d2e-6a9c0f31b804"
* entity[transaction].type = $BasicAuditEntityType#XrequestId
* entity[transaction].what.identifier.value = "req-uc1-20261106-001"

Instance: dis-audit-uc1-iti-x4-requester
InstanceOf: DISJobAuditEvent
Usage: #example
Title: "UC-1 ITI-x4 Completed Job Retrieval AuditEvent (Requester)"
Description: "Requester-side BALP-aligned AuditEvent for retrieving the completed UC-1 bulk cohort job output (ITI-x4), preserving the job identifier, evidence audit correlation, and dataspace transfer lineage."
* type = http://terminology.hl7.org/CodeSystem/audit-event-type#rest "Restful Operation"
* subtype[disTransaction] = $DISAuditEventSubtype#iti-x4-poll-job "ITI-x4 Poll or Retrieve Job Output"
* subtype[fhirInteraction] = http://hl7.org/fhir/restful-interaction#read "read"
* action = #R
* recorded = "2026-11-06T03:00:45Z"
* outcome = #0
* outcomeDesc = "Completed bulk job output and validated evidence retrieved (HTTP 200)."
* source.site = "connector.hospital.example.org"
* source.observer.identifier.system = "urn:ietf:rfc:3986"
* source.observer.identifier.value = "https://hospital.example.org/systems/dataspace-connector"
* source.observer.display = "Provider Dataspace Connector (De-Identification Requester)"
* source.type = http://terminology.hl7.org/CodeSystem/security-source-type#4 "Application Server"
* agent[requester].type = DCM#110153 "Source Role ID"
* agent[requester].who.identifier.system = "urn:ietf:rfc:3986"
* agent[requester].who.identifier.value = "https://hospital.example.org/systems/dataspace-connector"
* agent[requester].who.display = "Provider Dataspace Connector (De-Identification Requester)"
* agent[requester].requestor = true
* agent[requester].network.address = "https://connector.hospital.example.org"
* agent[requester].network.type = #5
* agent[manager].type = DCM#110152 "Destination Role ID"
* agent[manager].who.identifier.system = "https://dis.example.org/identifiers/manager"
* agent[manager].who.identifier.value = "example-de-id-manager"
* agent[manager].who.display = "Example De-ID Manager"
* agent[manager].requestor = false
* agent[manager].network.address = "https://dis-manager.hospital.example.org/fhir/jobs/uc1-bulk-cohort-job"
* agent[manager].network.type = #5
* entity[auditCorrelation].type = $DISAuditEntityType#audit-correlation "DIS Audit Correlation Identifier"
* entity[auditCorrelation].what.identifier.system = "https://dis.example.org/identifiers/audit"
* entity[auditCorrelation].what.identifier.value = "example-uc1-advanced-task"
* entity[workItem].type = http://terminology.hl7.org/CodeSystem/audit-entity-type#2 "System Object"
* entity[workItem].role = http://terminology.hl7.org/CodeSystem/object-role#20 "Job"
* entity[workItem].what.identifier.system = "https://requester.example.org/dis/job-identifiers"
* entity[workItem].what.identifier.value = "uc1-bulk-cohort-job"
* entity[dataspaceAgreement].type = $DISAuditEntityType#dataspace-agreement "Dataspace Agreement Identifier"
* entity[dataspaceAgreement].role = http://terminology.hl7.org/CodeSystem/object-role#13 "Security Resource"
* entity[dataspaceAgreement].what.identifier.system = "urn:ietf:rfc:3986"
* entity[dataspaceAgreement].what.identifier.value = "urn:uuid:3c8b2b10-5c74-4e8a-9b3f-9a21f4b0c112"
* entity[dataspaceTransfer].type = $DISAuditEntityType#dataspace-transfer "Dataspace Transfer Identifier"
* entity[dataspaceTransfer].role = http://terminology.hl7.org/CodeSystem/object-role#20 "Job"
* entity[dataspaceTransfer].what.identifier.system = "urn:ietf:rfc:3986"
* entity[dataspaceTransfer].what.identifier.value = "urn:uuid:7e41d9a2-1f3b-4c60-8d2e-6a9c0f31b804"
* entity[transaction].type = $BasicAuditEntityType#XrequestId
* entity[transaction].what.identifier.value = "req-uc1-20261106-009"

Instance: dis-audit-uc2-iti-x3-deidentifier
InstanceOf: DISTaskAuditEvent
Usage: #example
Title: "UC-2 ITI-x3 Task Execution AuditEvent (De-Identifier, R5 Payload)"
Description: "De-Identifier-side BALP-aligned AuditEvent for executing the UC-2 R5 diagnostic report de-identification task (ITI-x3), recording ruleSetId, payloadBinding, and payloadVersion without exposing job-level authorization, dataspace agreements, salts, or lookup contents."
* type = http://terminology.hl7.org/CodeSystem/audit-event-type#rest "Restful Operation"
* subtype[disTransaction] = $DISAuditEventSubtype#iti-x3-submit-task "ITI-x3 Submit De-Identification Task"
* subtype[fhirInteraction] = http://hl7.org/fhir/restful-interaction#operation "operation"
* action = #E
* recorded = "2026-11-06T03:00:00Z"
* outcome = #0
* outcomeDesc = "De-identification task completed and output passed validation (HTTP 200)."
* source.site = "de-identifier.hospital.example.org"
* source.observer.identifier.system = "https://dis.example.org/identifiers/worker"
* source.observer.identifier.value = "example-worker"
* source.observer.display = "Example De-Identifier"
* source.type = http://terminology.hl7.org/CodeSystem/security-source-type#4 "Application Server"
* agent[manager].type = DCM#110153 "Source Role ID"
* agent[manager].who.identifier.system = "https://dis.example.org/identifiers/manager"
* agent[manager].who.identifier.value = "example-de-id-manager"
* agent[manager].who.display = "Example De-ID Manager"
* agent[manager].requestor = true
* agent[manager].network.address = "https://dis-manager.hospital.example.org"
* agent[manager].network.type = #5
* agent[deIdentifier].type = DCM#110152 "Destination Role ID"
* agent[deIdentifier].who.identifier.system = "https://dis.example.org/identifiers/worker"
* agent[deIdentifier].who.identifier.value = "example-worker"
* agent[deIdentifier].who.display = "Example De-Identifier"
* agent[deIdentifier].requestor = false
* agent[deIdentifier].network.address = "https://de-identifier.hospital.example.org/fhir/$submit-dis-task"
* agent[deIdentifier].network.type = #5
* entity[auditCorrelation].type = $DISAuditEntityType#audit-correlation "DIS Audit Correlation Identifier"
* entity[auditCorrelation].what.identifier.system = "https://dis.example.org/identifiers/audit"
* entity[auditCorrelation].what.identifier.value = "job-51-imaging-report-r5"
* entity[workItem].type = http://terminology.hl7.org/CodeSystem/audit-entity-type#2 "System Object"
* entity[workItem].role = http://terminology.hl7.org/CodeSystem/object-role#20 "Job"
* entity[workItem].what.identifier.system = "https://dis.example.org/dis/assignment-identifiers"
* entity[workItem].what.identifier.value = "grouped-fhir-task-imaging-report-r5"
* entity[executionPlan].type = $DISAuditEntityType#execution-plan "DIS Execution Plan"
* entity[executionPlan].role = http://terminology.hl7.org/CodeSystem/object-role#13 "Security Resource"
* entity[executionPlan].what.reference = "https://dis.example.org/fhir/DocumentReference/grouped-fhir-plan-imaging-report-r5/_history/1"
* entity[executionPlan].detail[ruleSetId].type = "ruleSetId"
* entity[executionPlan].detail[ruleSetId].valueString = "remove-direct-link"
* entity[executionPlan].detail[payloadBinding].type = "payloadBinding"
* entity[executionPlan].detail[payloadBinding].valueString = "DIS-FHIR-Payload"
* entity[executionPlan].detail[payloadVersion].type = "payloadVersion"
* entity[executionPlan].detail[payloadVersion].valueString = "R5"
* entity[transaction].type = $BasicAuditEntityType#XrequestId
* entity[transaction].what.identifier.value = "req-uc2-task-r5-001"
