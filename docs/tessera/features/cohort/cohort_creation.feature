@authorized-tier @cohort
Feature: Create a cohort and receive a durable identifier
  As an approved investigator
  I want "create cohort" to freeze my result and give me a UUID
  So that my scripts can retrieve the same data whenever they run

  Background:
    Given I am signed in as Dr. Rivera in the project "Lipids and Glycemia"
    And I have a cohort of 8,825 participants with selected variables
    And the current data release is "2026.4"

  @US-COH-01 @mvp
  Scenario: Creating a cohort returns a UUID immediately
    When I create the cohort
    Then I receive a snapshot UUID within 2 seconds
    And the snapshot's status is "queued" or "running"
    And I am shown a ready-to-paste retrieval call for Python and R

  @US-COH-02 @mvp
  Scenario: Follow progress to completion
    Given I created a cohort and received a UUID
    When I check the snapshot's status while it runs
    Then I see its state and the fraction completed
    And when extraction finishes the state is "ready"
    And I am notified that the snapshot is ready

  @US-COH-03 @mvp
  Scenario: A snapshot contains only participants my authorization covered at creation
    Given participants in "HCS" "c3" match my criteria but I am not approved for "HCS" "c3"
    When the snapshot is ready
    Then it contains 8,825 participants
    And none of them is from "HCS" "c3"

  @US-COH-03 @mvp
  Scenario: A snapshot is frozen when newer data is published
    Given my snapshot is ready and pinned to data release "2026.4"
    When data release "2027.1" is published with corrected and additional values
    Then retrieving my snapshot returns the same rows and values as before
    And the snapshot still reports data release "2026.4"

  @US-COH-03 @mvp
  Scenario: The definition and release behind a snapshot are recorded
    Given my snapshot is ready
    When I open the snapshot's details
    Then I see the exact cohort definition, the data release, who created it and when

  @US-COH-04 @mvp
  Scenario: Manage my snapshots
    Given I have several snapshots in the project
    When I open my snapshots
    Then I see each with its name, state, creation date, size and retention deadline
    And I can rename and describe a snapshot

  @US-COH-04 @mvp
  Scenario: Deleting a snapshot makes its UUID unusable
    Given my snapshot is ready
    When I delete it
    Then retrieving by that UUID reports that the snapshot is gone
    And its stored data is scheduled for purge

  @US-COH-05 @r2
  Scenario: Re-materialize a cohort on a newer data release
    Given my snapshot is pinned to data release "2026.4"
    And data release "2027.1" has been published
    When I re-materialize the cohort on "2027.1"
    Then I receive a new snapshot UUID
    And the new snapshot is linked to the earlier one as its predecessor
    And the earlier snapshot is unchanged and still retrievable

  @US-COH-06 @mvp
  Scenario: Cancel a running creation
    Given I created a cohort and its snapshot is "running"
    When I cancel it
    Then the snapshot's state becomes "cancelled"
    And any partial data is discarded
    And retrieving by that UUID reports that the snapshot was cancelled

  @US-COH-07 @mvp
  Scenario: A repeated create request does not create a duplicate
    Given I sent a create request and the connection dropped before I saw the answer
    When I send the same request again with the same idempotency key
    Then I receive the same snapshot UUID as the first request produced
    And only one extraction has run

  @US-COH-07 @mvp
  Scenario: A failed creation explains itself and can be retried
    Given extraction of my snapshot fails because storage is unavailable
    When I check the snapshot's status
    Then the state is "failed" with a reason I can understand
    And I can retry, keeping the same UUID

  @US-COH-08 @r2
  Scenario: Snapshots expire with the project
    Given the project "Lipids and Glycemia" ends on 30 June 2027
    And I have a ready snapshot in that project
    When the date is 31 May 2027
    Then I am warned that the snapshot will expire in 30 days
    And after 30 June 2027 retrieving it reports that it has expired

  @US-COH-09 @r2
  Scenario: A provenance manifest supports the methods section
    Given my snapshot is ready
    When I download its provenance manifest
    Then it contains the cohort definition, data release, datasets and consent groups, row counts, content digests and suggested citations
    And it records which obligations, if any, were applied

  @US-COH-10 @r2
  Scenario: Quotas are enforced with a clear message
    Given the project may run 3 snapshot creations at once
    And 3 creations are running
    When I create another cohort
    Then I am told the concurrency quota is reached and how to proceed
    And no new extraction starts
