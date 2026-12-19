@sdk
Feature: Use the platform from analysis scripts
  As an analyst
  I want to retrieve a cohort from my own language with one call
  So that my analysis starts from data and stays current with access rules

  Background:
    Given Dr. Rivera created a snapshot with a single table of 8,825 rows
    And the snapshot is ready
    And I am Dr. Rivera

  @US-SDK-01 @mvp
  Scenario: Python returns a data frame
    Given I have installed the Python SDK
    When I retrieve the snapshot by UUID as a pandas data frame
    Then the data frame has 8,825 rows and the snapshot's columns
    And each column's type matches the snapshot's data model

  @US-SDK-02 @mvp
  Scenario: R returns a data frame
    Given I have installed the R SDK
    When I retrieve the snapshot by UUID as a tibble
    Then the tibble has 8,825 rows and the snapshot's columns
    And each column's type matches the snapshot's data model

  @US-SDK-03 @US-SDK-04 @US-SDK-05 @US-SDK-06 @r3
  Scenario Outline: Every SDK retrieves the same table
    Given I have installed the "<language>" SDK
    When I retrieve the snapshot by UUID as "<native type>"
    Then I receive 8,825 rows with the snapshot's columns and types

    Examples:
      | language | native type                 |
      | Rust     | Arrow record batches        |
      | Kotlin   | a flow of typed rows        |
      | C#       | an async sequence of rows   |
      | Swift    | an async sequence of rows   |

  @US-SDK-07 @mvp
  Scenario: Sign in once from an interactive session
    Given I have not signed in from this computer before
    When I connect with the SDK
    Then I am given a short code and an address to approve the sign-in in my browser
    And after I approve, my credentials are kept in the operating system's credential store
    And connecting again does not ask me to sign in

  @US-SDK-07 @mvp
  Scenario: Unattended jobs use a token from the environment
    Given a personal access token is set in the job's environment
    When the job connects with the SDK
    Then it retrieves the snapshot without any interactive step

  @US-GET-10 @mvp
  Scenario Outline: Tools without an SDK use plain HTTPS
    Given I have a personal access token
    When I retrieve the snapshot from "<tool>" using its built-in web request with the token
    Then I receive the complete table in a form "<tool>" reads natively

    Examples:
      | tool   |
      | MATLAB |
      | SAS    |
      | curl   |

  @US-SDK-08 @r2
  Scenario: Run the whole workflow from code
    When I search the dictionary, run an exact count, create a cohort and wait for it, all from the SDK
    Then I receive a snapshot UUID and can retrieve its data in the same session

  @US-SDK-08 @r2
  Scenario: An invalid cohort definition is caught before it is sent
    When I build a cohort definition in the SDK that references an unknown variable
    Then the SDK reports the error and its location without contacting the server

  @US-SDK-13 @r2
  Scenario Outline: Receive an EHR cohort as FHIR or as tables
    Given an EHR snapshot of 12,000 patients with 96,400 laboratory results
    When I ask the "<language>" SDK for the snapshot's "<form>"
    Then I receive <result>

    Examples:
      | language | form                          | result                                              |
      | Python   | Observation resources         | 96,400 FHIR Observation resources                   |
      | Python   | measurement table             | a data frame of 96,400 rows                         |
      | R        | Observation resources         | 96,400 FHIR Observation resources                   |
      | R        | measurement table             | a tibble of 96,400 rows                             |
      | Python   | flattened Observation view    | a data frame with one row per Observation           |

  @US-SDK-13 @r2
  Scenario: Download a FHIR bulk export with the SDK
    Given an EHR snapshot
    When I ask the SDK to export it as FHIR to a folder
    Then the SDK starts the export, waits for it and writes one newline-delimited file per resource type

  @US-SDK-08 @US-DISC-05 @mvp
  Scenario: Size a cohort from code without credentials
    Given I have not signed in
    When I build a cohort with the SDK and ask for its count
    Then I receive a count protected by the open-tier disclosure policy

  @US-SDK-11 @r2
  Scenario: The SDK reports withheld rows
    Given my approval for "HCS" "c2" has expired
    When I retrieve the snapshot with the SDK
    Then I receive 6,850 rows
    And the result carries the number of rows withheld by class of reason
    And a warning is emitted once

  @US-SDK-11 @r2
  Scenario: The SDK returns one consistent table when access changes mid-download
    Given a withdrawal is recorded while my SDK is part-way through a paged download
    When the download completes
    Then the table I receive reflects a single effective version
    And it excludes the withdrawn participant

  @US-SDK-11 @r2
  Scenario: Ask whether a snapshot changed without downloading it
    Given I retrieved the snapshot yesterday
    When I ask the SDK whether it has changed since
    Then I get an answer without any rows being transferred

  @US-SDK-12 @r2 @security
  Scenario: Caching is off unless I turn it on
    When I retrieve the snapshot twice with default settings
    Then the SDK contacts the server both times
    And nothing is written to disk

  @US-SDK-12 @r2 @security
  Scenario: A cached copy is revalidated before use
    Given I enabled the encrypted local cache and retrieved the snapshot
    And a participant has since withdrawn consent
    When I retrieve the snapshot again
    Then the SDK discards the cached copy and returns the current data

  @US-SDK-12 @r2 @security
  Scenario: A cached copy is not used when the server cannot be reached
    Given I enabled the encrypted local cache and retrieved the snapshot
    When I retrieve the snapshot again while offline
    Then the SDK reports that the data cannot be verified
    And it does not return the cached copy

  @US-SDK-09 @r2
  Scenario Outline: SDKs behave identically
    Given the shared conformance vectors
    When the "<language>" SDK runs them
    Then every vector passes

    Examples:
      | language |
      | Python   |
      | R        |
      | Rust     |
      | Kotlin   |
      | C#       |
      | Swift    |
