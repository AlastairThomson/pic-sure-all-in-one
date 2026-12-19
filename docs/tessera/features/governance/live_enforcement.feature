@authorized-tier @governance
Feature: Retrieval always reflects current authorization and consent
  As a study participant, a data steward and an analyst
  I want every retrieval filtered by who may see what right now
  So that a withdrawal or a lapsed approval takes effect without anyone recreating a cohort

  Background:
    Given Dr. Rivera created a snapshot whose single table holds:
      | dataset | consent group | rows  |
      | HCS     | c1            | 4,210 |
      | HCS     | c2            | 1,975 |
      | CDR     | c1            | 2,640 |
    And the snapshot is ready
    And Dr. Rivera holds a current authorization covering all three consent groups
    And each consent group's withdrawal takes effect at once
    And changes take effect within 60 seconds of the platform learning of them

  @US-LIVE-01 @mvp
  Scenario: A consent withdrawal removes the participant from the next retrieval
    Given the participant "HCS-000017" in "HCS" "c1" is in the snapshot
    When the steward records that "HCS-000017" has withdrawn consent
    And Dr. Rivera retrieves the snapshot 60 seconds later
    Then the table has 8,824 rows
    And no row belongs to "HCS-000017"

  @US-LIVE-01 @mvp
  Scenario: A withdrawal also applies to counts and to new cohorts
    When the steward records that "HCS-000017" has withdrawn consent
    Then exact counts, open cohort counts and the next published variable profiles no longer include "HCS-000017"
    And a cohort created afterwards does not contain "HCS-000017"

  @US-LIVE-02 @mvp
  Scenario: An expired approval removes that consent group's rows
    When Dr. Rivera's approval for "HCS" "c2" expires
    And Dr. Rivera retrieves the snapshot
    Then the table has 6,850 rows
    And no row belongs to "HCS" "c2"

  @US-LIVE-02 @mvp
  Scenario: A revoked approval takes effect without waiting for expiry
    When the steward revokes Dr. Rivera's approval for "CDR" "c1"
    And Dr. Rivera retrieves the snapshot 60 seconds later
    Then the table has 6,185 rows

  @US-LIVE-02 @mvp
  Scenario: Losing every approval refuses the retrieval and says why
    When Dr. Rivera's authorizations for all three consent groups end
    And Dr. Rivera retrieves the snapshot
    Then the retrieval is refused because there is no current access
    And the answer names what lapsed and who can renew it
    And no rows are returned

  @US-LIVE-03 @mvp
  Scenario: The response reports what was withheld and why
    Given the steward recorded that "HCS-000017" has withdrawn consent
    And Dr. Rivera's approval for "HCS" "c2" has expired
    When Dr. Rivera retrieves the snapshot
    Then the response reports 8,825 rows stored, 6,849 returned and 1,976 withheld
    And it reports 1,975 withheld because access is not current
    And it reports 1 withheld because a participant's data was revoked
    And it identifies no withheld participant

  @US-LIVE-10 @mvp
  Scenario: Renewed approval brings the rows back
    Given Dr. Rivera's approval for "HCS" "c2" expired
    When the approval is renewed
    And Dr. Rivera retrieves the snapshot using the same UUID
    Then the table has 8,825 rows

  @US-LIVE-10 @mvp
  Scenario: New access never adds rows that were not in the snapshot
    Given participants in "HCS" "c3" matched the cohort's criteria but were not included at creation
    When Dr. Rivera becomes approved for "HCS" "c3"
    And Dr. Rivera retrieves the snapshot
    Then the table still has 8,825 rows

  @US-LIVE-04 @mvp
  Scenario: A collaborator receives only what they are approved for
    Given Sam is a member of the same project, approved only for "HCS" "c1"
    When Sam retrieves the snapshot using Dr. Rivera's UUID
    Then Sam receives 4,210 rows
    And Sam's response reports 4,615 rows withheld because access is not current

  @US-LIVE-05 @r2
  Scenario: A change during a paged download is signalled
    Given Dr. Rivera has retrieved the first page of the table
    When the steward records a withdrawal for a participant on a later page
    And Dr. Rivera retrieves the remaining pages
    Then the remaining pages exclude the withdrawn participant
    And each later response signals that the effective version changed since the first page

  @US-LIVE-06 @r2
  Scenario: Holders are notified when a snapshot's effective content changes
    When the steward records a withdrawal for a participant in the snapshot
    Then Dr. Rivera is notified that the snapshot's content has changed
    And the notification states how many rows are affected and the class of reason
    And it reminds Dr. Rivera of the obligation to refresh or destroy earlier copies

  @US-LIVE-07 @r2
  Scenario: Withdrawn data is physically purged within the steward's deadline
    Given the steward's purge deadline is 30 days
    When the steward records that "HCS-000017" has withdrawn consent
    Then within 30 days no stored snapshot contains any row for "HCS-000017"
    And the purge is recorded in the audit log

  @US-LIVE-08 @r2
  Scenario: A change of consent group is respected
    Given the participant "HCS-000042" is in the snapshot under "HCS" "c2"
    When the steward records that "HCS-000042" has moved to consent group "c3"
    And Dr. Rivera, who is not approved for "HCS" "c3", retrieves the snapshot
    Then no row belongs to "HCS-000042"

  @US-LIVE-09 @r2
  Scenario: A retracted data release blocks the snapshots built on it
    When the steward retracts the data release the snapshot is pinned to
    And Dr. Rivera retrieves the snapshot
    Then the retrieval is refused because the release was retracted
    And Dr. Rivera is offered re-materialization on a current release

  @US-AUTH-07 @US-LIVE-02 @mvp @security
  Scenario: If approvals cannot be verified, nothing is served
    Given the delivery service has been unable to refresh governance state for longer than the allowed staleness
    When Dr. Rivera retrieves the snapshot
    Then the retrieval is refused as temporarily unverifiable
    And no rows are returned

  @US-LIVE-01 @mvp @security
  Scenario: Stored snapshot files cannot be fetched around the filter
    When any user asks for a direct storage address for the snapshot's files
    Then none is provided
    And a bulk export is produced through the same filter as every other retrieval
