export enum AccountPage {
  login,
  profile,
  home
}

export function validUserID(value: string): boolean {
  return value.length > 0 && !/[\s\x00-\x1f\x7f-\x9f]/.test(value)
}

export function validNickname(value: string): boolean {
  return !!value.trim() && !/[\x00-\x1f\x7f-\x9f\u2028\u2029]/.test(value)
}

export function destination(expected: string, loggedIn: boolean, actual?: string,
  nickname?: string, avatarURL?: string): AccountPage {
  if (!loggedIn || !expected || actual !== expected) {
    return AccountPage.login
  }
  return nickname?.trim() && avatarURL?.trim() ? AccountPage.home : AccountPage.profile
}
