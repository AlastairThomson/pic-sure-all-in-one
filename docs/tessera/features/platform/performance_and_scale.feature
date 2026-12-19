@platform @perf
Feature: Interactive at tens of millions of participants
  As a platform operator
  I want the service-level targets met at the design scale
  So that the platform stays interactive without a bespoke database

  Background:
    Given the synthetic "tier L" data release is loaded:
      | quantity                 | value          |
      | participant records      | 50 million     |
      | curated variables        | 5,000          |
      | observation facts        | 100 billion    |
      | clinical events (OMOP)   | 50 billion     |
      | access units             | 2,000          |

  @US-OPS-07 @r2
  Scenario: Dictionary search is fast
    When 2,000 concurrent visitors search the dictionary
    Then the 95th percentile response time is at most 300 milliseconds

  @US-OPS-07 @r2
  Scenario: Counts are interactive
    When 500 concurrent users run counts with up to 20 non-temporal criteria
    Then the 95th percentile response time is at most 1 second
    And the 99th percentile response time is at most 3 seconds

  @US-OPS-07 @r2
  Scenario: Breakdowns and distributions are interactive
    When 500 concurrent users request breakdowns and distributions within their cohorts
    Then the 95th percentile response time is at most 2 seconds

  @US-OPS-07 @r2
  Scenario: Temporal counts complete promptly
    When users run counts with temporal criteria
    Then the 95th percentile completion time is at most 10 seconds

  @US-OPS-07 @r2
  Scenario Outline: Snapshot creation completes within its target
    When a user creates a wide snapshot of <participants> participants and <variables> variables
    Then the snapshot is ready within <limit>

    Examples:
      | participants | variables | limit      |
      | 1 million    | 100       | 5 minutes  |
      | 50 million   | 100       | 60 minutes |

  @US-OPS-07 @r2
  Scenario Outline: Retrieval streams at the target rate
    When a user retrieves a 10-million-row table as "<format>"
    Then the first rows arrive within 1 second
    And the stream sustains at least <rate> rows per second

    Examples:
      | format | rate      |
      | JSON   | 50,000    |
      | Arrow  | 1,000,000 |

  @US-OPS-07 @US-LIVE-01 @r2
  Scenario: Governance changes take effect on time under load
    Given 500 concurrent users are retrieving snapshots
    When a steward records 1,000 withdrawals
    Then every retrieval started more than 60 seconds later excludes all 1,000 participants

  @US-OPS-07 @r2
  Scenario: The live filter costs little
    When a user retrieves a table with the full set of approvals
    And the same user retrieves it with approval for half of its access units
    Then throughput per returned row in the second retrieval is at least 80 % of the first

  @US-OPS-07 @r2
  Scenario: Capacity grows by adding workers
    Given count throughput is measured with 4 query workers
    When the query workers are doubled to 8
    Then count throughput increases by at least 1.7 times

  @US-OPS-07 @r2
  Scenario: Results at scale are correct
    When a sample of 1,000 generated cohort definitions is counted by the engine
    Then every count equals the count from an independent reference evaluation of the same data
