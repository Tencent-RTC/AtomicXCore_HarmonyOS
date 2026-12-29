@Builder
export function LiveIDLabel(value: string, fieldID: string) {
  Text(value).width('100%').constraintSize({ minHeight: 44 }).fontSize(17)
    .textAlign(TextAlign.Center).wordBreak(WordBreak.BREAK_ALL).copyOption(CopyOptions.LocalDevice)
    .accessibilityDescription($r('app.string.common_live_id')).id(fieldID)
}
