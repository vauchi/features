# SPDX-FileCopyrightText: 2026 Mattia Egloff <mattia.egloff@pm.me>
#
# SPDX-License-Identifier: GPL-3.0-or-later
@recovery @root-delegation @guardian @post-quantum @planned @issue-1664
Feature: Root-Delegated Device Recovery
  As a Vauchi user
  I want an offline recovery root and an independent emergency root to govern my ordinary devices
  So that a stolen phone or copied backup cannot take over my identity, and I can recover from total loss without trusting any server

  # ADR-089: Root-Delegated Device Recovery (planned, not built; vauchi/private#1664)
  # Supersedes ADR-018, ADR-083, and proposed ADR-088.

  Scenario: Setup generates independent offline root and emergency seeds
    Given Alice creates a new root-delegated identity
    Then an independent 32-byte root seed and an independent 32-byte emergency seed are generated
    And a stable identity identifier is derived from both initial public keys
    And Alice records the 24-word paper backup of the root seed
    And no raw post-quantum private key material appears in the paper backup
    And Alice's ordinary daily device holds its own delegated device keys and certificate
    And the ordinary device retains neither recovery seed, nor a wrapped copy, nor any guardian share after setup finishes

  Scenario: Contact exchange pins root keys, emergency keys, and trust tier
    Given Alice has a root-delegated identity with an authorized ordinary phone
    When Alice exchanges cards with Bob in person
    Then Bob pins Alice's stable identity identifier, current root public key, emergency public key, and device certificate
    And Bob records the contact at the in-person verified trust tier
    When Alice instead exchanges cards with Carol via a remote Link
    Then Carol pins Alice's root public key, emergency public key, and device certificate
    And Carol records the contact visibly as Remote

  Scenario: Routine device replacement with the root preserves retained devices and retires the lost phone
    Given Alice has an authorized phone and an authorized tablet
    And Bob and Carol have exchanged cards with Alice
    And Carol is offline during the replacement
    When Alice loses her phone and unlocks the root seed on a new phone
    And Alice approves a replacement registry that retains her tablet and retires her lost phone
    Then the new phone signs one contact-independent registry certificate at the next monotonic sequence under the same root generation
    And the root seed and intermediate secrets are zeroized immediately after the certificate is durable
    And Alice's tablet continues working without relinking
    And Bob rejects further updates from the retired phone and accepts updates from the new phone
    And when Carol comes online later, Carol accepts the same signed registry certificate asynchronously without Alice re-entering the root seed
    And neither the root public key nor the emergency public key changes

  Scenario: Self-removal of an ordinary device cannot authorize a replacement
    Given Alice has an authorized ordinary phone that is compromised
    When the compromised phone deletes its local profile and issues a self-revocation request
    Then contacts do not accept a replacement registry without a root-signed registry certificate

  Scenario: Local two-of-three guardian setup keeps shares and guardian metadata off relays
    Given Alice has a root-delegated identity
    When Alice splits the emergency seed into two-of-three Shamir shares
    And Alice distributes one sealed hybrid post-quantum share locally via QR or Bluetooth to each of three guardians
    Then each guardian receives only their own sealed share and learns no other guardian identities
    And contacts learn no guardian identities or threshold policy
    And relay traces contain zero guardian setup, maintenance, or share-release traffic
    And designation alone is not shown as verified readiness
    And readiness decays to stale or unknown until another local verification confirms the current ceremony

  Scenario: Two-of-three guardian recovery rotates both recovery roots atomically
    Given Alice has three guardians holding valid shares of her emergency seed
    And Alice loses all devices and her paper root backup
    When Alice creates a clean device with fresh keys and presents an unverified recovery challenge in person to two guardians
    And both guardians verify Alice in person, confirm the bound short code, and release their sealed shares locally
    Then the clean device reconstructs the emergency seed and verifies its public-key fingerprint before importing any state
    And the clean device generates fresh independent next root and emergency seeds
    And the clean device signs one contact-independent emergency rotation certificate at the next root generation with sequence zero
    And Alice records the new paper root backup and locally redistributes fresh shares of the new emergency seed
    And the old emergency seed, new recovery seeds, and shares are zeroized immediately after durable confirmation
    And online and offline contacts update both recovery public keys and the device registry atomically
    And compromised previous devices and sessions are rejected in favor of fresh hybrid sessions

  Scenario: Guardian recovery tolerates one corrupted share via pair search
    Given Alice presents a valid recovery challenge locally to all three guardians
    And two guardians return honest share releases for the current ceremony
    And one guardian returns a corrupted share release
    When the recovering device evaluates all pairs among the three releases
    Then the device identifies the honest pair matching the agreed emergency public-key fingerprint
    And recovery completes without restarting the ceremony

  Scenario: Invalid, single, duplicate, expired, or mixed-ceremony guardian releases are rejected
    Given Alice starts a guardian recovery ceremony on a clean device
    When the device receives only one valid share release, a duplicate release, an expired release, a wrong-recipient release, or shares from two different ceremonies
    Then reconstruction is refused with no partial state imported

  Scenario: A compromised root cannot authorize its own replacement
    Given an attacker compromises Alice's root seed while her emergency seed stays protected by her guardians
    When the attacker signs an emergency rotation certificate using the root key
    Then every contact refuses the certificate and keeps the existing root and emergency pins
    When Alice subsequently completes a two-of-three guardian recovery using the emergency root
    Then contacts atomically replace both recovery pins and reject the compromised root

  Scenario: Stale sequences, conflicting authorizations, and unknown versions fail closed
    Given Bob holds Alice's pinned identity at root generation 1 and registry sequence 2
    When Bob receives a registry certificate for generation 1 and sequence 1 or 2 with a different authorization
    Then Bob refuses the certificate without changing stored state
    When Bob receives a duplicate copy of the already accepted certificate for generation 1 and sequence 2
    Then Bob handles it idempotently without error or state corruption
    When Bob receives any certificate, challenge, or share release carrying an unknown format version, unknown suite version, trailing bytes, or oversized device list
    Then Bob refuses the payload before allocation or state mutation without silent downgrade

  Scenario: Restored backup enters uncertain recovery state and blocks certificate replay
    Given Bob restores an older encrypted backup that predates Alice's latest device replacement
    Then Alice's contact record enters uncertain recovery state on Bob's restored device
    And Bob's device refuses to accept a replayed older recovery certificate
    And Bob's device must reconcile with a current sibling device or verify Alice in person before accepting another recovery certificate

  Scenario: Guardian maintenance distinguishes device replacement from untrusted guardian revocation
    Given Alice has three guardians and one guardian becomes unavailable
    Then Alice can still inspect recovery health and perform maintenance with the two remaining guardians
    When Alice re-shares the same emergency seed without an emergency rotation
    Then shares retained by a former guardian are not revoked
    When Alice needs to revoke trust in a former guardian
    Then Alice performs an emergency rotation to a fresh emergency seed and distributes fresh shares
    When two of three guardians become unavailable
    Then guardian recovery is reported unavailable and Alice falls back to the paper root or in-person re-exchange

  Scenario: Recovery preserves contact privacy rules and avoids recovery-specific relay bursts
    Given Alice has customized per-contact visibility, field grants, blocked contacts, and one-sided stopped updates
    When Alice replaces her phone or completes an emergency root rotation
    Then every contact's visibility rules, field grants, blocked state, and stopped-update state remain preserved
    And static device certificates are content-addressed and deduplicated across contacts
    And recovery certificates travel over the existing fixed-slot cohort trickle without a recovery-specific burst
    And contacts show explicit pending-recovery status until they accept the new registry

  Scenario: Duress profile holds no recovery authority and refuses recovery operations
    Given Alice unlocks the app under her duress profile
    Then the duress profile contains neither recovery seed nor real guardian shares
    And any attempt to authorize a registry certificate or emergency rotation under duress is refused
