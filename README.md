# sync-1password 

## Overview

These scripts provide bidirectional synchronization between environment variable files (.env) and 1Password Secure Notes.

## Prerequisites

### 1. Install 1Password CLI

```bash
brew install 1password-cli
```

### 2. Install jq (for reverse synchronization)

```bash
brew install jq
```

### 3. Sign in to 1Password

```bash
op signin
```

Alternatively, you will be prompted to sign in automatically when running the scripts.

## Scripts

### 1. sync-env-to-1password.sh

Reads an environment variable file (.env) and saves it to a 1Password Secure Note.

#### Usage

```bash
./sync-env-to-1password.sh <env_file_path> <vault_name> <item_title>
```

#### Examples

```bash
# Save production environment variables
./sync-env-to-1password.sh .env.prod "Private" "Data Pipeline Payment Consumer - PROD"

# Save staging environment variables
./sync-env-to-1password.sh .env.stg "Private" "Data Pipeline Payment Consumer - STG"

# Save development environment variables
./sync-env-to-1password.sh .env "Private" "Data Pipeline Payment Consumer - DEV"
```

#### How it works

1. Reads the specified environment variable file
2. Converts each environment variable to a text-type field
3. Creates or overwrites a 1Password Secure Note
4. Displays the list of saved fields

### 2. sync-1password-to-env.sh

Reads environment variables from a 1Password Secure Note and exports them to a .env file.

#### Usage

```bash
./sync-1password-to-env.sh <vault_name> <item_title> <output_env_file>
```

#### Examples

```bash
# Download production environment variables
./sync-1password-to-env.sh "Private" "Data Pipeline Payment Consumer - PROD" .env.prod

# Download staging environment variables
./sync-1password-to-env.sh "Private" "Data Pipeline Payment Consumer - STG" .env.stg

# Download development environment variables
./sync-1password-to-env.sh "Private" "Data Pipeline Payment Consumer - DEV" .env
```

#### How it works

1. Retrieves the specified Secure Note from 1Password
2. Converts all fields to KEY=VALUE format
3. Saves to the specified file
4. ⚠️ **Warning**: Make sure to add the generated file to .gitignore!

## Security Considerations

1. **Protect environment variable files**
   ```bash
   # Add to .gitignore
   .env*
   !.env.example
   !sample.env
   ```

2. **Set file permissions**
   ```bash
   chmod 600 .env.prod
   chmod 600 .env.stg
   ```

3. **Choose the right 1Password vault**
   - Use a vault with appropriate access controls for sensitive information
   - Use a team vault when team sharing is needed

## Workflow Examples

### Initial Setup (Local → 1Password)

```bash
# 1. Create environment variable file
cp sample.env .env.prod
vim .env.prod  # Enter actual values

# 2. Upload to 1Password
./sync-env-to-1password.sh .env.prod "Private" "Data Pipeline Payment Consumer - PROD"

# 3. Delete local file (optional)
rm .env.prod
```

### Deployment (1Password → Server)

```bash
# 1. Download environment variables from 1Password
./sync-1password-to-env.sh "Private" "Data Pipeline Payment Consumer - PROD" .env.prod

# 2. Load environment variables
export $(cat .env.prod | xargs)

# 3. Run application
python main.py
```

### Sharing with Team Members

```bash
# Share directly from 1Password or use the script
./sync-1password-to-env.sh "Team Vault" "Data Pipeline Payment Consumer - PROD" .env.prod
```

## Troubleshooting

### 1Password CLI Authentication Error

```bash
# Sign in again
op signin --force
```

### Item Not Found

```bash
# Check vault and item list
op vault list
op item list --vault "Private"
```

### Fields Not Saved Correctly

- Check if the environment variable file contains special characters or line breaks
- Verify that quotes are properly escaped if needed in values

## References

- [1Password CLI Official Documentation](https://developer.1password.com/docs/cli/)
- [1Password CLI Reference](https://developer.1password.com/docs/cli/reference/)
