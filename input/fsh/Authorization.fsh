Extension: DISCanonicalVersion
Id: dis-canonical-version
Title: "DIS Canonical Version"
Description: "Exact canonical URL and business version (url|version) identifying a DIS policy or execution plan DocumentReference."
* ^status = #active
* ^experimental = false
* ^context[+].type = #element
* ^context[=].expression = "DocumentReference"
* value[x] 1..1
* value[x] only canonical
* value[x] obeys dis-source-policy-version

Profile: DISDataRequestAuthorization
Parent: DocumentReference
Id: DIS-DataRequestAuthorization
Title: "DIS Data Request Authorization"
Description: "One issued revision of a DIS Data Request Authorization carried as a versioned FHIR R4 DocumentReference wrapping a canonical W3C ODRL 2.2 Agreement (application/ld+json). Cryptographic authenticity is anchored via a detached DIS Signature Provenance (JWS)."
* ^status = #active
* ^experimental = false
* id 1..1
* meta.versionId 1..1
* masterIdentifier 1..1
* masterIdentifier.system 1..1
* masterIdentifier.system = "urn:ietf:rfc:3986" (exactly)
* masterIdentifier.value 1..1
* masterIdentifier.value obeys dis-absolute-iri
* identifier 0..*
* identifier.system 1..1
* identifier.system = "urn:ietf:rfc:3986" (exactly)
* identifier.value 1..1
* identifier.value obeys dis-absolute-iri
* status 1..1
* type 1..1
* type = https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-document-type#data-request-authorization
* subject 0..0
* author 1..1
* author only Reference(Organization)
* author.identifier 1..1
* author.identifier.system 1..1
* author.identifier.system = "urn:ietf:rfc:3986" (exactly)
* author.identifier.value 1..1
* author.identifier.value obeys dis-absolute-iri
* description 1..1
* content 1..1
* content.attachment.contentType 1..1
* content.attachment.contentType = #"application/ld+json" (exactly)
* content.attachment.data 1..1
* content.attachment.url 0..0
* content.format 1..1
* content.format = https://profiles.ihe.net/ITI/DIS/CodeSystem/dis-odrl-format#data-request-authorization

Profile: DISSignatureProvenance
Parent: Provenance
Id: DIS-SignatureProvenance
Title: "DIS Detached Signature Provenance"
Description: "Detached cryptographic signature attestation (JWS) anchoring the authenticity and integrity of a versioned DIS Data Request Authorization, Policy, or Execution Plan DocumentReference."
* ^status = #active
* ^experimental = false
* id 1..1
* target 1..1
* target only Reference(DISDataRequestAuthorization or DISPolicy or DISExecutionPlan)
* target.reference 1..1
* target.reference obeys dis-signature-target-reference
* recorded 1..1
* agent 1..*
* agent.type 1..1
* agent.who 1..1
* signature 1..1
* signature.type 1..*
* signature.when 1..1
* signature.who 1..1
* signature.targetFormat 1..1
* signature.sigFormat 1..1
* signature.sigFormat = #application/jose (exactly)
* signature.data 1..1

Invariant: dis-signature-target-reference
Description: "Target identifies either an exact versioned DocumentReference on an HTTPS FHIR server or a local contained DocumentReference."
Severity: #error
Expression: "$this.matches('^https://[^?# ]+/DocumentReference/[A-Za-z0-9.-]{1,64}/_history/[A-Za-z0-9.-]{1,64}$') or $this.matches('^#[A-Za-z0-9.-]{1,64}$')"
