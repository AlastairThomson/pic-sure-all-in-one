@governance
Feature: Policy decisions that can be trusted, explained and reproduced
  As an investigator, a source policy steward and an auditor
  I want one evaluation procedure whose answers are consistent and explained
  So that a pre-check can be relied on and a grant can be accounted for

  Background:
    Given the decision point evaluates use contexts under BDGO draft 0.2
    And the source "HCS" requires identity proofing, current training, an institutional co-signature, a local ethics determination and a decision by the HCS access committee

  @US-PDP-01 @mvp
  Scenario Outline: The pre-check and the binding evaluation agree
    Given a use context in which <situation>
    When it is evaluated in advisory mode and again in binding mode
    Then both evaluations return "<decision>"
    And both give the same reasons

    Examples:
      | situation                                                    | decision      |
      | every requirement is met and the authority has approved      | Permit        |
      | the project's purpose is incompatible with every consent group | Deny        |
      | a named user's training has expired                          | Deny          |
      | the ethics determination has not been supplied               | Indeterminate |
      | the authority has not yet decided                            | Indeterminate |
      | a prerequisite pathway is not yet held                       | Indeterminate |

  @US-PDP-01 @mvp
  Scenario: The decision point passes the ontology's competency questions
    When BDGO's competency questions are run against the decision point
    Then every question gives the expected answer

  @US-PDP-01 @mvp
  Scenario: The decision point agrees with the reference prototype
    Given the fixtures shared with BDGO's pre-check prototype
    When both evaluate every fixture
    Then they return the same decision for each

  @US-AUTH-09 @mvp @security
  Scenario: An advisory evaluation never produces a grant
    Given a use context for which an advisory evaluation returns Permit
    When no binding evaluation has been made
    Then no authorization exists
    And an attempt to record an authorization on the strength of the advisory evaluation is rejected

  @US-PDP-02 @mvp
  Scenario: A refusal says why and what would change it
    Given Jo's training has expired
    When Jo requests an exact count over "HCS"
    Then the refusal states that the decision is Deny because Jo's training is not current
    And it states that renewing the training would change the decision

  @US-PDP-02 @mvp
  Scenario: An undetermined result names what is missing and who supplies it
    Given a use context with no ethics determination
    When it is evaluated
    Then the decision is Indeterminate
    And the unmet requirement is named, with who satisfies it

  @US-PDP-03 @mvp
  Scenario: An incompatible consent group does not block the compatible ones
    Given a non-commercial health research project on dementia
    And "HCS" has consent groups "c1" General research use, "c2" Health, medical and biomedical research and "c3" Disease-specific: cardiovascular
    When the project is evaluated against "HCS"
    Then "c1" and "c2" remain in scope
    And "c3" is reported as incompatible, with its reason
    And the source as a whole is not refused

  @US-PDP-03 @mvp @security
  Scenario: A compatible consent group does not unlock an incompatible one
    Given an authorization that covers "HCS" consent groups "c1" and "c2"
    When its holder counts, creates a snapshot or retrieves
    Then no participant from "c3" is counted or returned

  @US-PDP-04 @mvp @security
  Scenario Outline: Uncertainty never produces access
    Given a use context in which <problem>
    When it is evaluated in binding mode
    Then the decision is not Permit
    And no authorization is recorded

    Examples:
      | problem                                                                  |
      | the data release requested cannot be resolved                            |
      | two applicable policy versions conflict                                  |
      | a requirement rests on a profile assertion that is unverified            |
      | an evidence item was issued by an issuer the platform does not trust     |
      | an evidence item's signature does not verify                             |
      | an evidence item is valid but covers a different project                 |
      | commercial intent is undetermined and a commercial condition applies     |

  @US-PDP-04 @US-REQ-09 @mvp @security
  Scenario Outline: One kind of approval never stands in for another
    Given a use context whose only approval evidence is <evidence>
    When it is evaluated
    Then the requirement for <other requirement> is still unmet

    Examples:
      | evidence                              | other requirement                  |
      | an institutional co-signature         | a local ethics determination       |
      | an institutional co-signature         | an access-committee decision       |
      | a local ethics determination          | an access-committee decision       |
      | an access-committee decision          | a local ethics determination       |

  @US-PDP-04 @mvp
  Scenario: An ethics outcome counts only if the pathway accepts it
    Given the "HCS" pathway accepts an approval or an exemption as the ethics outcome
    When a use context supplies a waiver of consent as its ethics determination
    Then the ethics requirement is still unmet

  @US-PDP-06 @mvp
  Scenario: Every decision records the versions it used
    When any policy evaluation is recorded
    Then it records its mode, decision, reasons, unmet requirements and incompatible consent groups
    And it records the versions of the policy set and of each source profile it used

  @US-PDP-06 @mvp
  Scenario: A past decision can be reproduced after the rules have changed
    Given a binding evaluation was recorded under version 4.2 of the "HCS" profile
    And the profile has since moved to version 4.3
    When the recorded use context is re-evaluated under the versions pinned in the record
    Then the decision and reasons are the same as recorded

  @US-PDP-06 @US-STW-01 @mvp
  Scenario: A new profile version triggers re-evaluation of the grants it affects
    Given authorizations exist that were evaluated under version 4.2 of the "HCS" profile
    When the steward publishes version 4.3 with a change that affects them
    Then those authorizations are re-evaluated under version 4.3
    And any that would no longer be permitted are suspended and their holders told why

  @US-AUTH-10 @mvp
  Scenario: A lapse suspends the grants that depended on it, for that person only
    Given an authorization names Dr. Rivera, Sam and Jo and depends on each person's training
    When Sam's training expires
    Then Sam can no longer count, create snapshots or retrieve under that authorization
    And Dr. Rivera and Jo are unaffected

  @US-AUTH-10 @mvp
  Scenario: Renewal lifts a suspension without a new request
    Given Sam's access is suspended because Sam's training expired
    When Sam renews the training
    Then Sam's access is active again within 60 seconds
    And no new access request was needed

  @US-AUTH-10 @mvp
  Scenario: A lapsed institutional agreement suspends everything that rests on it
    Given three authorizations for Lakeview University researchers depend on the university's standing agreement
    When the agreement expires
    Then all three authorizations are suspended
    And they resume when the agreement is renewed

  @US-PDP-07 @r2
  Scenario: Standing obligations are listed with their deadlines
    Given Dr. Rivera's authorization carries a progress report due at month 11 and an acknowledgment duty
    When Dr. Rivera opens the obligations for that authorization
    Then each obligation shows who is responsible, what triggers it, its deadline and what counts as fulfilling it

  @US-PDP-07 @r2
  Scenario: A reminder arrives before an obligation falls due
    Given a progress report is due at month 11
    When month 10 begins
    Then Dr. Rivera is reminded that the report is due

  @US-PDP-07 @r2
  Scenario: A missed obligation is escalated, not silently ignored
    Given a progress report was due and has not been submitted
    When the deadline passes
    Then the obligation is shown as overdue
    And it is escalated as the source's profile says

  @US-PDP-07 @US-COH-09 @r2
  Scenario: Acknowledgments from every source gather into one block
    Given a snapshot draws on "HCS" and "CDR", each with its own acknowledgment text
    When Dr. Rivera downloads the snapshot's provenance manifest
    Then it contains one acknowledgment block with both texts
    And each acknowledgment is tracked as its own obligation

  @US-PDP-08 @r2
  Scenario: The ledger answers what was authorized on a date
    Given Dr. Rivera's authorization was valid from 3 November 2026 to 2 November 2027
    When an auditor asks whether Dr. Rivera was authorized for "HCS" "c1" on 1 March 2027
    Then the answer is yes, with the authorization and its basis

  @US-PDP-08 @r2
  Scenario: The ledger distinguishes what was true from what was known
    Given a revocation effective 1 March 2027 was recorded on 4 March 2027
    When an auditor asks what the platform believed on 2 March 2027
    Then the answer is that the authorization was believed valid on that date
    And when the auditor asks what was valid on 2 March 2027 the answer is that it had been revoked
