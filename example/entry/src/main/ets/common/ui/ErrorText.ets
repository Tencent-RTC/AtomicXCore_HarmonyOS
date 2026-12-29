interface ErrorMessage {
  message: string
  labelID?: string
  inset?: number
}

@Builder
export function ErrorText($$: ErrorMessage) {
  if ($$.message.length > 0) {
    Text($$.message).width('100%').fontSize(14).fontColor('#BF252B')
      .wordBreak(WordBreak.BREAK_WORD).textAlign(TextAlign.Center)
      .id($$.labelID).padding($$.inset)
  }
}
