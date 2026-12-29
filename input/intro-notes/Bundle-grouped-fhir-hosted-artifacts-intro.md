### Readable JSON-LD attachments

This Bundle carries an [ODRL Agreement](examples-odrl.html#decoded-authorization-example) for both sets. The guide shows the decoded [R4 policy](examples-odrl.html#decoded-policy-example) and [R4 execution plan](examples-odrl.html#decoded-plan-example). The R5 attachments are shown below.

<a name="decoded-r5-policy"> </a>

### R5 ODRL De-Identification Policy Set

This JSON-LD is the decoded `DocumentReference.content.attachment.data` of `grouped-fhir-policy-imaging-report-r5`.

```json
{
  "@context": "https://profiles.ihe.net/ITI/DIS/schemas/dis-dpv-odrl-draft-1.jsonld",
  "@type": "Set",
  "uid": "https://governance.example.org/policies/imaging-report-subject-removal/versions/1.0",
  "profile": "disdpv:Policy",
  "dis:reversibilityMode": "irreversible",
  "obligation": [
    {
      "uid": "https://governance.example.org/policies/imaging-report-subject-removal/versions/1.0#remove-01",
      "target": {
        "@type": "AssetCollection",
        "source": "disdpv:personal-information",
        "refinement": [
          {
            "leftOperand": "disdpv:category",
            "operator": "eq",
            "rightOperand": {
              "@id": "pd:Identifying"
            }
          },
          {
            "leftOperand": "disdpv:personRole",
            "operator": "eq",
            "rightOperand": {
              "@id": "disdpv:patient"
            }
          },
          {
            "leftOperand": "disdpv:location",
            "operator": "eq",
            "rightOperand": {
              "@id": "disdpv:structured"
            }
          }
        ]
      },
      "action": "dis:remove"
    }
  ],
  "dis:ruleSets": {
    "@list": [
      {
        "dis:ruleSetId": "remove-direct-link",
        "dis:ruleOrder": {
          "@list": [
            {
              "@id": "https://governance.example.org/policies/imaging-report-subject-removal/versions/1.0#remove-01"
            }
          ]
        }
      }
    ]
  }
}
```

<a name="decoded-r5-plan"> </a>

### R5 ODRL Execution Plan Set

This JSON-LD is the decoded `DocumentReference.content.attachment.data` of `grouped-fhir-plan-imaging-report-r5`.

```json
{
  "@context": "https://profiles.ihe.net/ITI/DIS/schemas/dis-dpv-odrl-draft-1.jsonld",
  "@type": "Set",
  "uid": "https://dis.example.org/fhir/plans/imaging-report-r5/versions/1.0",
  "profile": "disdpv:ExecutionPlan",
  "dis:ruleSetId": "remove-direct-link",
  "dis:payloadBinding": "DIS-FHIR-Payload",
  "dis:payloadVersion": "R5",
  "dis:payloadSet": "imaging-report-r5",
  "obligation": [
    {
      "uid": "https://dis.example.org/fhir/plans/imaging-report-r5/versions/1.0#remove-01",
      "target": {
        "@type": "AssetCollection",
        "source": "https://source.example.org/fhir/r4/List/grouped-fhir-r5-input-list/_history/1",
        "refinement": {
          "leftOperand": "dis:fhirPath",
          "operator": "eq",
          "rightOperand": "DiagnosticReport.where(id = 'grouped-fhir-report-input').subject"
        }
      },
      "action": "dis:remove",
      "dis:sourceRule": {
        "@id": "https://governance.example.org/policies/imaging-report-subject-removal/versions/1.0#remove-01"
      }
    }
  ],
  "dis:ruleOrder": {
    "@list": [
      {
        "@id": "https://dis.example.org/fhir/plans/imaging-report-r5/versions/1.0#remove-01"
      }
    ]
  },
  "disdpv:mappingRevision": {
    "@id": "https://profiles.ihe.net/ITI/DIS/bindings/dis-fhir-r5-dpv-mapping-1.jsonld"
  }
}
```
