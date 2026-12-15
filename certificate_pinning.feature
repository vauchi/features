# SPDX-FileCopyrightText: 2026 Mattia Egloff <mattia.egloff@pm.me>
#
# SPDX-License-Identifier: GPL-3.0-or-later

@security @network
Feature: Certificate Pinning
  As a Vauchi user
  I want relay connections to verify server certificate fingerprints
  So that man-in-the-middle attacks on TLS are detected and blocked

  Background:
    Given I have an existing identity
    And I have a relay configured with a pinned certificate

  # ============================================================
  # Pin Verification
  # ============================================================

  @pin @implemented
  Scenario: Connection succeeds with matching certificate pin
    Given the relay presents a certificate matching the pinned fingerprint
    When I connect to the relay
    Then the connection should succeed
    And sync should proceed normally

  # One calm message for any certificate the app cannot verify: a chain no
  # bundled root trusts, a wrong name, an expired one, or a key that matches
  # no pin (owner decision 2026-12-15, vauchi/private#896).
  @pin @implemented
  Scenario: Connection rejected with mismatched certificate
    Given the relay presents a certificate the app cannot verify
    When I try to connect to the relay
    Then the connection should be rejected
    And I should be told the relay could not be verified
    And I should not be told that sync failed
    And no data should be sent to the relay

  @pin @implemented
  Scenario: Multiple pins allow certificate rotation
    Given the relay has two pinned certificate fingerprints
    And the relay presents a certificate matching the second pin
    When I connect to the relay
    Then the connection should succeed
    And the matching pin should be identified

  @pin @implemented
  Scenario: Empty pin list rejects all certificates
    Given the relay has no pinned certificates configured
    When I try to connect to the relay
    Then the connection should be rejected
    And I should see a configuration error

  # ============================================================
  # Pin Format
  # ============================================================

  @format @implemented
  Scenario: Pin is SHA-256 hash of the certificate's SPKI
    Given I have a relay's DER-encoded certificate
    When I compute the certificate pin
    Then the pin should be the SHA-256 hash of the certificate's SubjectPublicKeyInfo
    And the pin should be exactly 32 bytes

  @format @implemented
  Scenario: Pin computation is deterministic
    Given I compute the pin for the same certificate twice
    Then both pins should be identical

  # ============================================================
  # Security Properties
  # ============================================================

  @mitm @implemented
  Scenario: Detect MITM with forged certificate
    Given an attacker intercepts my relay connection
    And the attacker presents a valid but different TLS certificate
    When my client verifies the certificate pin
    Then the pin check should fail
    And the connection should be terminated immediately
    And a security event should be logged

  @mitm @implemented
  Scenario: Pin verification happens before sending data
    Given the relay presents a mismatched certificate
    When my client checks the certificate during the TLS handshake
    Then pin verification should occur before any application data is sent
    And my identity should not be revealed to the impersonating server

  @rotation @implemented
  Scenario: Graceful certificate rotation
    Given the relay operator is rotating certificates
    And both old and new certificate fingerprints are pinned
    When the relay switches to the new certificate
    Then connections should continue to succeed
    And the old pin can be removed after transition
