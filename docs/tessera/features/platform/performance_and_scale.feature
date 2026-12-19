@platform @perf
Feature: Interactive at 250 million lives
  As a platform operator
  I want the service-level targets met at the design scale
  So that the platform stays interactive without a bespoke database

  Background:
    Given the synthetic "tier XL" data release is loaded:
      | quantity                          | value          |
      | EHR lives (OMOP)                  | 250 million    |
      | clinical events                   | 500 billion    |
      | imaging-study records             | 2.5 billion    |
      | consented study participants      | 50 million     |
      | curated study variables           | 5,000          |
      | study observation facts           | 100 billion    |
      | consent groups                    | 2,000          |

  @US-OPS-07 @r2
  Scenario: Dictionary search and variable profiles are fast
    When 2,000 concurrent visitors search the dictionary and open variable profiles
    Then the 95th percentile response time is at most 300 milliseconds

  @US-OPS-07 @r2
  Scenario Outline: Counts are interactive on both tiers
    When <users> concurrent <tier> users run counts with up to 20 non-temporal criteria
    Then the 95th percentile response time is at most 1 second
    And the 99th percentile response time is at most 3 seconds

    Examples:
      | users | tier       |
      | 2,000 | open       |
      | 500   | authorized |

  @US-OPS-07 @r2
  Scenario: Breakdowns and distributions are interactive
    When 500 concurrent users request breakdowns and distributions within their cohorts
    Then the 95th percentile response time is at most 2 seconds

  @US-OPS-07 @r2
  Scenario: Means and medians within a cohort are interactive
    When 500 concurrent users request the mean and median of a variable within their cohorts
    Then the 95th percentile response time is at most 3 seconds

  @US-OPS-07 @r2
  Scenario: Temporal counts complete promptly
    When users run counts with temporal criteria over common laboratory concepts
    Then the 95th percentile completion time is at most 15 seconds

  @US-OPS-07 @US-OPS-09 @r2
  Scenario: Open-tier load does not degrade the authorized tier
    Given 2,000 concurrent open users are building cohorts
    When 500 concurrent authorized users run exact counts
    Then the authorized users' 95th percentile response time is still at most 1 second

  @US-OPS-07 @r2
  Scenario Outline: Snapshot creation completes within its target
    When a user creates a snapshot of <cohort> with <content>
    Then the snapshot is ready within <limit>

    Examples:
      | cohort                     | content                 | limit      |
      | 1 million participants     | 100 study variables     | 5 minutes  |
      | 1 million patients         | 10 concept sets         | 10 minutes |
      | 50 million participants    | 100 study variables     | 60 minutes |

  @US-OPS-07 @r2
  Scenario Outline: Retrieval streams at the target rate
    When a user retrieves 10 million records as "<form>"
    Then the first records arrive within 1 second
    And the stream sustains at least <rate> records per second

    Examples:
      | form             | rate      |
      | FHIR resources   | 20,000    |
      | JSON table rows  | 50,000    |
      | Arrow            | 1,000,000 |

  @US-OPS-07 @US-GET-12 @r2
  Scenario: A large FHIR bulk export completes
    When a user exports a cohort of 1 million patients with 2 billion resources as FHIR Bulk Data
    Then the export is offered as parallel outputs
    And it can be downloaded in full without any output exceeding its time limit

  @US-OPS-07 @US-LIVE-01 @r2
  Scenario: Governance changes take effect on time under load
    Given 500 concurrent users are retrieving snapshots
    When a steward records 1,000 withdrawals
    Then every retrieval started more than 60 seconds later excludes all 1,000 participants

  @US-OPS-07 @r2
  Scenario: The live filter costs little
    When a user retrieves a table with the full set of approvals
    And the same user retrieves it with an authorization covering half of its consent groups
    Then throughput per returned row in the second retrieval is at least 80 % of the first

  @US-OPS-07 @r2
  Scenario: Capacity grows by adding workers
    Given count throughput is measured with 8 query workers
    When the query workers are doubled to 16
    Then count throughput increases by at least 1.7 times

  @US-OPS-07 @US-ING-08 @r2
  Scenario: A release with profiles publishes in bounded time
    When a data release at this scale is published
    Then variable profiles for every variable are computed within the publication window

  @US-OPS-07 @r2
  Scenario: Results at scale are correct
    When a sample of 1,000 generated cohort definitions is counted by the engine
    Then every count equals the count from an independent reference evaluation of the same data
