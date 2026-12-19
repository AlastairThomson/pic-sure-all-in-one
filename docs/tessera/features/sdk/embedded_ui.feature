@sdk @ui
Feature: Use the platform's interface inside other environments
  As a tool developer or analyst
  I want the search and cohort-builder interface where I already work
  So that I do not switch tools to define a cohort

  @US-SDK-10 @r3
  Scenario: Build a cohort inside a notebook
    Given I am signed in through the Python SDK in a notebook
    When I open the cohort-builder component in a cell and create a cohort
    Then the snapshot UUID is available to the next cell as a variable

  @US-SDK-10 @r3
  Scenario: Embed the search component in a web page
    Given a web page that includes the UI kit
    When I place the dictionary-search component on the page
    Then visitors can search the open tier from that page
    And the component follows the page's theme

  @US-SDK-10 @r3
  Scenario Outline: Native applications host the interface
    Given an application built with the "<language>" SDK on "<platform>"
    When the application opens the SDK's cohort-builder view
    Then the user signs in through the system browser
    And the application receives the snapshot UUID when a cohort is created

    Examples:
      | language | platform |
      | Swift    | iOS      |
      | Swift    | macOS    |
      | Kotlin   | Android  |
      | C#       | Windows  |

  @US-SDK-10 @US-DISC-11 @r3
  Scenario: Embedded components remain accessible
    When any UI kit component is embedded in a host
    Then it passes the same WCAG 2.1 AA checks as the web application
