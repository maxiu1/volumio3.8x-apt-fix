#!/bin/bash

# Define the codename (Buster in this case) and the new base URL
OLD_BASE="http://deb.debian.org/debian"
NEW_BASE="http://archive.debian.org/debian"
CODENAME="buster"

echo "Starting automated archive repository conversion for Debian ${CODENAME}..."
echo "--------------------------------------------------------"

# 1. Search for relevant sources files
# We check the main sources.list and all files in sources.list.d/
SOURCES_FILES=("/etc/apt/sources.list" $(grep -rl "${CODENAME}" /etc/apt/sources.list.d/ 2>/dev/null))

# Filter out non-existent files
VALID_FILES=()
for FILE in "${SOURCES_FILES[@]}"; do
    if [[ -f "$FILE" ]]; then
        VALID_FILES+=("$FILE")
    fi
done

if [ ${#VALID_FILES[@]} -eq 0 ]; then
    echo "No files containing the '${CODENAME}' codename found in the standard locations."
    echo "Script finished (No changes made)."
    exit 0
fi

echo "Files to be processed:"
printf "* %s\n" "${VALID_FILES[@]}"
echo "--------------------------------------------------------"

# 2. Iterate through valid files and perform the replacement
for FILE in "${VALID_FILES[@]}"; do
    
    echo "Processing file: $FILE"
    
    # 2a. Create a backup of the original file
    BACKUP_FILE="${FILE}.bak.$(date +%Y%m%d_%H%M%S)"
    cp "$FILE" "$BACKUP_FILE"
    echo "  > Backup created: $BACKUP_FILE"
    
    # 2b. Perform the substitution using sed
    # -i option means edit file in place
    # The regex only targets lines starting with 'deb' or 'deb-src' and containing the OLD_BASE and CODENAME
    # We use a space before CODENAME to ensure we don't accidentally match 'buster-updates' base
    # NOTE: The main security repository (security.debian.org) is intentionally NOT modified.
    sed -i "/^\(deb\|deb-src\).*${OLD_BASE}.* ${CODENAME}/s|${OLD_BASE}|${NEW_BASE}|g" "$FILE"
    
    # Check if any substitution occurred
    if grep -q "${NEW_BASE}" "$FILE" && grep -q "${CODENAME}" "$FILE"; then
        echo "  > Successfully changed repository URL to ${NEW_BASE}"
    else
        echo "  > No lines matching the criteria were found or changed in this file."
    fi

done

# 3. Final Step: Update the package index
echo "--------------------------------------------------------"
echo "Repository sources updated. Running 'sudo apt update' now..."
sudo apt update

echo "--------------------------------------------------------"
echo "Script completed. Check the output above for any remaining errors."
