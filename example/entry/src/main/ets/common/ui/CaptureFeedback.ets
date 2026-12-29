import { ErrorText } from './ErrorText'

interface CaptureErrors {
  cameraError: string
  micError: string
}

@Builder
export function CaptureFeedback($$: CaptureErrors) {
  if ($$.cameraError || $$.micError) {
    Column({ space: 4 }) {
      ErrorText({ message: $$.cameraError })
      ErrorText({ message: $$.micError })
    }.width('100%')
  }
}
