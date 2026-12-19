@governance @security
Feature: Audit, tier isolation and data protection
  As a security and privacy officer
  I want proof of who accessed what, and structural limits on what each part can reach
  So that the platform can be authorized and trusted

  @US-OPS-04 @mvp
  Scenario: Every retrieval is audited
    Given Dr. Rivera retrieves a snapshot table
    When I look up the audit record for that retrieval
    Then it records the user, project, snapshot, table, authorization, consent groups, environment, rows returned, rows withheld, governance version, client and time
    And it contains no data values

  @US-OPS-04 @mvp
  Scenario Outline: Every kind of data access is audited
    When a user performs "<action>"
    Then an audit record of that action exists

    Examples:
      | action                       |
      | an open-tier cohort query    |
      | an exact count               |
      | a cohort creation            |
      | a snapshot export            |
      | a file link resolution       |
      | a consent withdrawal entry   |
      | a grant change               |

  @US-OPS-04 @mvp
  Scenario: Tampering with the audit log is detectable
    Given the audit log has been anchored to write-once storage
    When a record is altered or removed from the log
    Then verification of the log fails and identifies where the chain breaks

  @US-OPS-06 @mvp
  Scenario: The open tier cannot reach row-level data
    Given the open-tier service's own credentials and network position
    When it attempts to read fact tables, index files, snapshot files or the identity map
    Then every attempt is denied by the infrastructure

  @US-OPS-06 @mvp
  Scenario: The disclosure policy is applied before any number reaches the open tier
    When the open tier asks the protected plane for a count, breakdown, distribution or statistic
    Then every value it receives has already had the disclosure policy applied
    And a hidden value arrives as a marker, never as a number

  @US-OPS-10 @r2
  Scenario: Data is encrypted in transit and at rest with managed keys
    When I inspect the deployment
    Then every network connection uses TLS 1.3 or mutual TLS
    And every stored object is encrypted under a key held in the key manager
    And each snapshot has its own data key

  @US-OPS-10 @r2
  Scenario: Destroying a snapshot's key makes its data unreadable
    Given a snapshot has been deleted
    When its purge completes
    Then its data key no longer exists
    And its stored objects can no longer be decrypted

  @US-OPS-10 @r2
  Scenario: Federal deployments use validated cryptography
    Given the deployment is configured for the federal profile
    When I inspect the cryptographic module in use
    Then it is a FIPS 140-3 validated module operating in its approved mode
