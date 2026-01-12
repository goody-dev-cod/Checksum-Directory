# Address Book Smart Contract

A robust contact management system for the Stacks blockchain with built-in address validation and checksum verification.

## Overview

This smart contract provides a decentralized address book solution that allows users to store and manage contact information on-chain. Each contact entry includes STX addresses with cryptographic checksum validation to ensure data integrity.

## Features

- Add, update, and delete contacts
- Store contact information including name, STX address, phone, email, and notes
- Automatic checksum generation and validation for STX addresses
- Favorite contacts functionality
- Name-based contact lookup
- Per-user contact limits (configurable by contract owner)
- Contact counter and statistics tracking

## Constants

### Error Codes

- `ERR-NOT-AUTHORIZED (u100)` - User is not authorized to perform the action
- `ERR-CONTACT-NOT-FOUND (u101)` - Contact does not exist
- `ERR-CONTACT-ALREADY-EXISTS (u102)` - Contact with the same name already exists
- `ERR-INVALID-NAME (u103)` - Invalid contact name format
- `ERR-INVALID-ADDRESS (u104)` - Invalid STX address format
- `ERR-CHECKSUM-MISMATCH (u105)` - Address checksum validation failed
- `ERR-INVALID-PHONE (u106)` - Invalid phone number format
- `ERR-INVALID-EMAIL (u107)` - Invalid email format
- `ERR-MAX-CONTACTS-REACHED (u108)` - User has reached maximum contact limit
- `ERR-INVALID-CONTACT-ID (u109)` - Contact ID does not exist
- `ERR-INVALID-MAX-VALUE (u110)` - Invalid maximum value provided

## Data Structures

### Contact Record

```clarity
{
    name: (string-ascii 100),
    stx-address: principal,
    address-checksum: (buff 32),
    phone: (optional (string-ascii 20)),
    email: (optional (string-ascii 100)),
    notes: (optional (string-utf8 500)),
    created-at: uint,
    updated-at: uint,
    is-favorite: bool
}
```

## Public Functions

### add-contact

Adds a new contact to the address book.

**Parameters:**
- `name` - Contact name (1-100 ASCII characters)
- `stx-address` - Valid STX principal address
- `phone` - Optional phone number (7-20 ASCII characters)
- `email` - Optional email address (3-100 ASCII characters)
- `notes` - Optional notes (up to 500 UTF-8 characters)

**Returns:** Contact ID (uint)

**Validation:**
- Name must be unique per user
- STX address must be a valid standard principal
- User must not have reached maximum contact limit
- Phone and email must meet length requirements if provided

### update-contact

Updates an existing contact's information.

**Parameters:**
- `contact-id` - ID of the contact to update
- `name` - Updated contact name
- `stx-address` - Updated STX address
- `phone` - Updated phone number (optional)
- `email` - Updated email address (optional)
- `notes` - Updated notes (optional)

**Returns:** `(ok true)` on success

**Validation:**
- Contact must exist and belong to the caller
- All field validations apply as in add-contact
- If name changes, new name must not conflict with existing contacts

### delete-contact

Deletes a contact from the address book.

**Parameters:**
- `contact-id` - ID of the contact to delete

**Returns:** `(ok true)` on success

**Requirements:**
- Contact must exist and belong to the caller

### toggle-favorite

Toggles the favorite status of a contact.

**Parameters:**
- `contact-id` - ID of the contact to toggle

**Returns:** New favorite status (boolean)

### verify-address-checksum

Verifies that a provided checksum matches the stored checksum for a contact's address.

**Parameters:**
- `contact-id` - ID of the contact
- `provided-checksum` - Checksum to verify (32-byte buffer)

**Returns:** `(ok true)` if checksum matches

### update-max-contacts

Updates the maximum number of contacts allowed per user. Only callable by contract owner.

**Parameters:**
- `new-max` - New maximum (must be between 1 and 10,000)

**Returns:** `(ok true)` on success

## Read-Only Functions

### get-contact

Retrieves a contact by owner and contact ID.

**Parameters:**
- `owner` - Principal address of the contact owner
- `contact-id` - ID of the contact

**Returns:** Contact record or none

### get-contact-by-name

Retrieves a contact by owner and name.

**Parameters:**
- `owner` - Principal address of the contact owner
- `name` - Name of the contact

**Returns:** Contact record or none

### get-contact-count

Returns the total number of contacts for a given user.

**Parameters:**
- `owner` - Principal address of the user

**Returns:** Contact count (uint)

### get-address-checksum

Calculates the checksum for a given STX address.

**Parameters:**
- `address` - Principal address

**Returns:** 32-byte checksum buffer

### verify-checksum

Verifies if a checksum matches a given address.

**Parameters:**
- `address` - Principal address
- `checksum` - 32-byte checksum buffer to verify

**Returns:** Boolean indicating match status

### get-max-contacts

Returns the current maximum contacts per user limit.

**Returns:** Maximum contact count (uint)

### get-total-contacts

Returns the total number of contacts across all users.

**Returns:** Total contact count (uint)

### get-contract-owner

Returns the contract owner's principal address.

**Returns:** Principal address of contract owner