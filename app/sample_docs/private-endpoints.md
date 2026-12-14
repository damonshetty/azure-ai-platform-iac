# Private endpoints

A private endpoint gives an Azure service a private IP address inside your virtual network.
With public network access disabled, Azure OpenAI, Key Vault and Storage can only be reached through their private endpoints.
A private DNS zone such as privatelink.openai.azure.com makes the service name resolve to that private IP from inside the virtual network.
