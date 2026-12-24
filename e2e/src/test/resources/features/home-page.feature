@smoke
Feature: Home page
  The deployed app greets every visitor.

  Scenario: A visitor opens the home page
    When a visitor requests the home page
    Then the page says "End of the internet"
