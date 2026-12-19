@authorized-tier @retrieval @governance
Feature: Data is provisioned only into the environments a grant lists
  As a source policy steward
  I want rows delivered only where my source allows them to be processed
  So that "retrieve by UUID" never becomes a way around my environment rules

  Background:
    Given Dr. Rivera holds an authorization for "HCS" that lists only the "Secure Research Workspace"
    And Dr. Rivera created a snapshot under that authorization
    And the snapshot is ready

  @US-AUTH-12 @mvp
  Scenario: Retrieve from an environment the grant lists
    When Dr. Rivera retrieves the snapshot from a session inside the "Secure Research Workspace"
    Then the rows are returned

  @US-AUTH-12 @mvp @security
  Scenario: Retrieval from anywhere else is refused, with the reason
    When Dr. Rivera retrieves the snapshot from a laptop
    Then the retrieval is refused because the environment is not one the grant lists
    And the refusal names the environments the grant does list
    And no rows are returned

  @US-AUTH-12 @mvp @security
  Scenario: An environment is attested, not claimed
    When a request from a laptop claims to come from the "Secure Research Workspace" without the workspace's attestation
    Then the retrieval is refused
    And the attempt is recorded for the security officer

  @US-AUTH-12 @US-SDK-07 @mvp
  Scenario: The same call works unchanged inside the workspace
    Given a script that retrieves the snapshot by UUID with the SDK
    When the script runs inside the "Secure Research Workspace"
    Then it receives the data without any extra step
    And the SDK supplied the workspace's attestation by itself

  @US-AUTH-12 @mvp
  Scenario: A source that allows institution-managed systems is retrieved from them
    Given the source "CDR" allows institution-managed systems that meet its security profile
    And Dr. Rivera's authorization for "CDR" lists Lakeview University's research cluster
    When Dr. Rivera retrieves a "CDR" snapshot from that cluster
    Then the rows are returned

  @US-AUTH-12 @US-REQ-01 @mvp
  Scenario: The allowed environments are known before any request is made
    Given I am an anonymous visitor on the open tier
    When I open the governance card for "HCS"
    Then I see that "HCS" data may be processed only in the "Secure Research Workspace"

  @US-AUTH-12 @mvp
  Scenario: Sources with no environment in common cannot share a snapshot
    Given "HCS" allows only the "Secure Research Workspace" and another source allows only its own enclave
    When Dr. Rivera tries to create one snapshot that draws on both
    Then creation is refused because no environment is allowed by both sources
    And Dr. Rivera is offered a separate snapshot for each

  @US-AUTH-12 @mvp
  Scenario: Exact counts and snapshot creation are not tied to the environment
    When Dr. Rivera builds a cohort and views exact counts for "HCS" from a laptop
    Then the counts are shown
    And creating the snapshot is allowed
    And only retrieving its rows requires a listed environment
