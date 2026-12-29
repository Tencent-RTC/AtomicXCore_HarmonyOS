interface ValueRowProps {
  label: ResourceStr
  value: string
}

@Builder
export function ValueRow($$: ValueRowProps) {
  Row({ space: 12 }) {
    Text($$.label).fontSize(15).fontColor('#434854').layoutWeight(1)
    Text($$.value).fontSize(15).textAlign(TextAlign.End).constraintSize({ maxWidth: '56%' })
      .wordBreak(WordBreak.BREAK_WORD)
  }.width('100%').constraintSize({ minHeight: 32 })
}
