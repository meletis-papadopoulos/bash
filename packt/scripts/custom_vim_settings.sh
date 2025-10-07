#!/usr/bin/env bash

# Check if you are root user
if [[ "${UID}" -ne 0 ]]; then
  echo "You are not root!"
  exit 1
fi

# Vim settings for YAML editing
FILE="/etc/vim/vimrc"

# Check if file exists
if [[ ! -f "${FILE}" ]]; then
  echo "File ${FILE} doesn't exist."
  exit 1
fi

# If copy file exists, skip
if [[ -f "${FILE}.org" ]]; then
  echo "File already exists, skipping copy..." > /dev/null
else
  # Copy original vimrc file values
  cp -prv "${FILE}" "${FILE}.org" > /dev/null
fi

# Check if file was copied successfully
if [[ ${?} -eq 0 ]]; then
  echo "File was successfully copied" > /dev/null
else
  echo "Failed to copy original Vim file"
  exit 1
fi

# Check if custom settings have already been applied
if grep -q "^\"Custom Vim settings" "${FILE}"; then
    echo "Custom Vim settings already applied, skipping..."
else
  # Append custom Vim settings
  {
    echo "\"Custom Vim settings"
    echo "set ai"
    echo "set nu"
    echo "set et"
    echo "set ts=2"
    echo "set sw=2"
    echo "autocmd BufNewFile,BufRead * setlocal formatoptions-=cro"
    echo "set ignorecase"
    echo "set smartcase"
    echo "set visualbell"
    echo "set background=dark"
    echo "syntax enable"
    echo "colorscheme pablo"
  } >> "${FILE}"

  # Check if append was successful
  if [[ ${?} -eq 0 ]]; then
    echo "Vim settings were updated successfully!"
  else
    echo "Failed to update vimrc"
    exit 1
  fi
fi

exit 0