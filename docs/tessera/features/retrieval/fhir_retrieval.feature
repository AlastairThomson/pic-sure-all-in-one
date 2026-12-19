@authorized-tier @retrieval @rwd
Feature: Retrieve EHR cohorts as FHIR, or as tables
  As an analyst
  I want EHR cohorts as FHIR by default and as tables when I ask
  So that FHIR tooling works unchanged and tabular tooling is still served

  EHR data is stored in OMOP. FHIR resources are rendered from it at retrieval, so
  the two forms always describe the same data and both pass through the live filter.

  Background:
    Given the dataset "MEN" holds EHR data in OMOP CDM 5.4
    And Dr. Rivera created a snapshot of 12,000 patients with their conditions and 96,400 laboratory results
    And the snapshot is ready
    And I am Dr. Rivera, authenticated with a valid token

  @US-GET-11 @r2
  Scenario: An EHR cohort is FHIR by default
    When I request the snapshot's data without stating a format
    Then I receive FHIR R4
    And I am given an address for each resource type the snapshot contains

  @US-GET-11 @r2
  Scenario: Page through one resource type
    When I request the snapshot's "Observation" resources and follow each "next" link until there is none
    Then I have received 96,400 Observation resources
    And no resource was received twice
    And every page is a FHIR searchset Bundle

  @US-GET-11 @r2
  Scenario: Narrow a FHIR request by code
    When I request "Observation" resources with the LOINC code for Hemoglobin A1c
    Then every resource I receive carries that code

  @US-GET-11 @r2
  Scenario: The same cohort as tables
    When I request the snapshot through GA4GH Data Connect
    Then I see the OMOP tables "person", "condition_occurrence" and "measurement"
    And "person" has 12,000 rows
    And "measurement" has 96,400 rows

  @US-GET-11 @US-RWD-04 @r2
  Scenario: FHIR and tables describe the same data
    When I retrieve the snapshot as FHIR resources and again as tables
    Then there is one Patient for each "person" row
    And there is one laboratory Observation for each "measurement" row
    And each Observation's value, unit and date equal those of its "measurement" row

  @US-GET-11 @r2
  Scenario: The capability statement says exactly what is supported
    When I request the snapshot's FHIR capability statement
    Then it lists the resource types and search parameters available for this snapshot
    And a request outside that list is rejected with an explanation

  @US-RWD-04 @r2
  Scenario: Resources use standard codings
    When I retrieve a laboratory Observation and a Condition
    Then the Observation's code is a LOINC coding and its unit is a UCUM unit
    And the Condition's code is a SNOMED CT coding

  @US-RWD-04 @r2
  Scenario: Every reference resolves within the snapshot
    When I retrieve every resource in the snapshot
    Then every subject reference resolves to a Patient I also received

  @US-RWD-04 @r2
  Scenario: Rendered resources are valid FHIR
    When every resource in the snapshot is validated against FHIR R4 and the declared profiles
    Then no resource fails validation

  @US-RWD-04 @US-RWD-05 @r2
  Scenario: De-identification is visible in the resources
    Given the snapshot was created under the de-identified tier
    When I retrieve a Patient resource
    Then it contains no name, no contact detail and no address finer than the permitted geography
    And it carries a security label stating how it was de-identified
    And its identifier is meaningful only within this snapshot

  @US-GET-12 @r2
  Scenario: Export the cohort with FHIR Bulk Data
    When I start a bulk export of the snapshot's Group for "Patient", "Condition" and "Observation"
    Then the request is accepted and I am given a status address
    And when the export completes I receive a manifest listing newline-delimited outputs for each resource type
    And the outputs contain resources for the cohort's 12,000 patients only

  @US-GET-12 @r2
  Scenario: The cohort is a FHIR Group
    When I request the snapshot's Group resource
    Then it describes a group of 12,000 patients

  @US-GET-12 @US-LIVE-01 @r2 @security
  Scenario: A withdrawal after an export is requested is still honored
    Given I started a bulk export and received its manifest
    When a patient in the cohort opts out before I download the outputs
    And I download the outputs
    Then they contain no resource for that patient

  @US-GET-12 @r2 @security
  Scenario: Bulk outputs are not direct links to stored files
    When I receive a bulk export manifest
    Then every output address requires my token
    And none is an address of stored snapshot files

  @US-LIVE-03 @US-GET-11 @r2
  Scenario: A FHIR response reports what was withheld
    Given my approval covers only part of the snapshot's data
    When I request the snapshot's "Observation" resources
    Then the Bundle includes an informational outcome stating how many resources were withheld, by class of reason
    And it identifies no withheld patient

  @US-LIVE-02 @US-GET-11 @r2
  Scenario: The live filter applies to FHIR exactly as to tables
    Given my approval for part of the snapshot's data has expired
    When I retrieve the snapshot as FHIR resources and again as tables
    Then the Patients I receive are exactly the "person" rows I receive

  @US-RWD-04 @r2
  Scenario: FHIR data as flattened views
    When I request the flattened view of Observation through GA4GH Data Connect
    Then I receive a table with one row per Observation and declared columns
