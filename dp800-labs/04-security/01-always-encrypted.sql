-- Table of contents
-- Initial Setup
-- Task 1 - Compare encryption mechanisms
-- Task 2 - Configure Always Encrypted
-- Task 3 - Verify client-side decryption
-- Task 4 - Implement server-side field encryption
-- Task 5 - Explain secure enclaves

-- Initial Setup
-- Always Encrypted and field encryption
-- Dp800Lab after M1-01; SSMS, local certificate store or Key Vault, .NET and SQLCMD.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Compare encryption mechanisms
-- Describe TDE, Always Encrypted and SQL column-level encryption in terms of protected data and where
-- keys and cryptography reside.


-- Record verification results here.

-- Task 2 - Configure Always Encrypted
-- Add NationalId and Notes to sales.Customer; seed customer 1 with synthetic LAB-0001 and a synthetic
-- note. Create CMK and CEK, encrypt NationalId deterministically and Notes randomly. Report metadata and
-- explain supported equality and join behavior.


-- Record verification results here.

-- Task 3 - Verify client-side decryption
-- Create a small .NET console app under 01-always-encrypted-app using Microsoft.Data.SqlClient and
-- Column Encryption Setting=Enabled; query NationalId and Notes for customer 1. Compare plaintext with
-- ciphertext from a connection without encryption enabled.


-- Record verification results here.

-- Task 4 - Implement server-side field encryption
-- Create master key if needed, certificate and AES symmetric key; add EncryptedReference to
-- sales.Customer, encrypt a synthetic reference for customer 1, return ciphertext and decrypted value
-- with ENCRYPTBYKEY/DECRYPTBYKEY. Keep password outside source.


-- Record verification results here.

-- Task 5 - Explain secure enclaves
-- Describe supported confidential comparisons, rich predicates and in-place encryption, and
-- key/client/attestation prerequisites.


-- Record verification results here.
