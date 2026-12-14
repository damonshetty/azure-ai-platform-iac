# Managed identity

A managed identity lets an app get Microsoft Entra ID tokens without storing a password or key.
The RAG API uses a user-assigned managed identity to call Azure OpenAI, read blobs and read Key Vault secrets.
Role assignments give the identity only the roles it needs, such as Cognitive Services OpenAI User and Storage Blob Data Reader.
