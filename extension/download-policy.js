// Only explicit extension-initiated downloads may claim a batch reservation.
export function ownsDownload(item, extensionId) {
  return Boolean(extensionId && item?.byExtensionId === extensionId);
}

export function interceptOrdinaryDownload(item, settings, extensionId) {
  return settings?.enabled === true &&
    settings?.manageSingleDownloads === true &&
    !ownsDownload(item, extensionId) && !item?.byExtensionId;
}
