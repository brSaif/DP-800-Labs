-- Table of contents
-- Initial Setup
-- Task 1 - Compare encryption mechanisms
-- Task 2 - Configure Always Encrypted
-- Task 3 - Verify client-side decryption
-- Task 4 - Implement server-side field encryption
-- Task 5 - Explain secure enclaves

-- Initial Setup
-- M4-01 solution. Run sections after M1-01 against local Dp800Lab.
-- Pause at the SSMS wizard and app steps. Use SQLCMD mode for the key setup below.
USE Dp800Lab;
GO

-- Task 1 - Compare encryption mechanisms
-- TDE protects database files, transaction logs and backups at rest.
-- Always Encrypted uses driver-held key access to protect selected values from the engine.
-- Column-level encryption below uses SQL Server keys and performs cryptography inside the engine.


-- Task 2 - Configure Always Encrypted
ALTER TABLE sales.Customer
    ADD NationalId varchar(24) COLLATE Latin1_General_BIN2 NULL,
        Notes nvarchar(200) NULL;
GO
UPDATE sales.Customer SET NationalId = 'LAB-0001', Notes = N'Synthetic customer note' WHERE CustomerId = 1;
GO

/*
On your Windows lab client, use SSMS with the same Windows identity that will run
the app. In Dp800Lab > Security > Always Encrypted Keys:

1. Create column master key LabCmk in the Current User certificate store. SSMS
   creates the database metadata and a local certificate or associates an existing one.
2. Create column encryption key LabCek under LabCmk. SSMS wraps the CEK using the CMK.
3. Right-click sales.Customer > Encrypt Columns. Select deterministic for NationalId
   and randomized for Notes, choose LabCek for both, then run the wizard.
4. Verify the resulting encryption metadata with the query below.

Deterministic encryption supports equality and equality joins when the columns have
matching type, collation, key and encryption settings. It reveals repeated values.
Randomized encryption conceals repeats and offers no general server-side searches
or comparisons without enclaves. Both can be read by an authorized client.
*/
SELECT name, encryption_type_desc, column_encryption_key_id
FROM sys.columns WHERE object_id = OBJECT_ID(N'sales.Customer') AND encryption_type IS NOT NULL;


-- Task 3 - Verify client-side decryption
/*
In a scratch terminal from the lab directory:
  dotnet new console -o 01-always-encrypted-app
  dotnet add 01-always-encrypted-app package Microsoft.Data.SqlClient
Save this as 01-always-encrypted-app/Program.cs. Set DP800_SQL to the local
connection string for Dp800Lab without storing its password in source control.

using Microsoft.Data.SqlClient;

var baseConnection = Environment.GetEnvironmentVariable("DP800_SQL")
    ?? throw new InvalidOperationException("Set DP800_SQL to the Dp800Lab connection string.");
var options = new SqlConnectionStringBuilder(baseConnection)
{
    ColumnEncryptionSetting = SqlConnectionColumnEncryptionSetting.Enabled
};
await using var connection = new SqlConnection(options.ConnectionString);
await connection.OpenAsync();
await using var command = new SqlCommand(
    "SELECT NationalId, Notes FROM sales.Customer WHERE CustomerId = 1", connection);
await using var rows = await command.ExecuteReaderAsync();
while (await rows.ReadAsync())
    Console.WriteLine($"{rows.GetString(0)}: {rows.GetString(1)}");

Run: dotnet run --project 01-always-encrypted-app
Run the same SELECT in SSMS using a connection with Always Encrypted disabled.
Expected app output: LAB-0001: Synthetic customer note.
Expected plain connection: binary ciphertext for both encrypted values.
*/


-- Task 4 - Implement server-side field encryption
-- Run this section in SQLCMD mode with LabMasterKeyPassword set locally to a
-- strong password. A database master key is only needed if it doesn't already exist.
-- Use a password without a single quote for this SQLCMD substitution.
IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = N'##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = '$(LabMasterKeyPassword)';
CREATE CERTIFICATE LabFieldCertificate WITH SUBJECT = 'DP-800 field encryption';
CREATE SYMMETRIC KEY LabFieldKey WITH ALGORITHM = AES_256
    ENCRYPTION BY CERTIFICATE LabFieldCertificate;
GO
ALTER TABLE sales.Customer ADD EncryptedReference varbinary(8000) NULL;
GO
OPEN SYMMETRIC KEY LabFieldKey DECRYPTION BY CERTIFICATE LabFieldCertificate;
UPDATE sales.Customer
SET EncryptedReference = EncryptByKey(Key_GUID(N'LabFieldKey'), N'REF-001')
WHERE CustomerId = 1;
SELECT CustomerId, EncryptedReference,
       CONVERT(nvarchar(30), DecryptByKey(EncryptedReference)) AS DecryptedReference
FROM sales.Customer WHERE CustomerId = 1;
CLOSE SYMMETRIC KEY LabFieldKey;
GO


-- Task 5 - Explain secure enclaves
-- Secure enclaves enable supported confidential comparisons, rich predicates and
-- in-place encryption operations. Use enclave-enabled keys and a supported
-- client/engine configuration with the applicable attestation settings.
