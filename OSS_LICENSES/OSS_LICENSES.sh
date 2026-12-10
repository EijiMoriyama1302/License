{
  echo "================================================================================"
  echo "THIRD-PARTY SOFTWARE NOTICES AND INFORMATION"
  echo "================================================================================"
  for pkg in $(dpkg-query -f '${Package}\n' -W); do
    if [ -f "/usr/share/doc/${pkg}/copyright" ]; then
      echo ""
      echo "--------------------------------------------------------------------------------"
      echo "Package: ${pkg} ($(dpkg-query -f '${Version}' -W ${pkg}))"
      echo "--------------------------------------------------------------------------------"
      cat "/usr/share/doc/${pkg}/copyright"
    fi
  done
  echo ""
  echo "================================================================================"
  echo "COMMON LICENSES (/usr/share/common-licenses)"
  echo "================================================================================"
  for lic in /usr/share/common-licenses/*; do
    if [ -f "$lic" ]; then
      echo ""
      echo "--------------------------------------------------------------------------------"
      echo "License File: ${lic}"
      echo "--------------------------------------------------------------------------------"
      cat "$lic"
    fi
  done
} > OSS_LICENSES.txt
