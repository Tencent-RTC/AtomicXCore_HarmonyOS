export enum ExampleID {
  startLive = 'pusher',
  liveList = 'list',
  watchLive = 'player',
  coGuestHost = 'seats',
  coGuestAudience = 'apply',
  coHost = 'coHost',
  pk = 'battle',
  deviceControl = 'devices',
  basicBeauty = 'beauty',
  audioEffect = 'effects',
  backgroundMusic = 'music',
  barrage = 'comments',
  like = 'likes',
  gift = 'gifts',
  audienceManagement = 'audience',
  liveStatistics = 'statistics'
}

export interface ExampleItem {
  id: ExampleID
  title: Resource
  description: Resource
  icon: Resource
}

export const basicExamples: ExampleItem[] = [
  { id: ExampleID.startLive, title: $r('app.string.home_start_live_title'),
    description: $r('app.string.home_start_live_description'), icon: $r('app.media.example_broadcast') },
  { id: ExampleID.liveList, title: $r('app.string.home_live_list_title'),
    description: $r('app.string.home_live_list_description'), icon: $r('app.media.example_list') },
  { id: ExampleID.watchLive, title: $r('app.string.home_watch_live_title'),
    description: $r('app.string.home_watch_live_description'), icon: $r('app.media.example_play') },
  { id: ExampleID.coGuestHost, title: $r('app.string.home_host_co_guest_management_title'),
    description: $r('app.string.home_host_co_guest_management_description'), icon: $r('app.media.example_grid') },
  { id: ExampleID.coGuestAudience, title: $r('app.string.home_audience_co_guest_title'),
    description: $r('app.string.home_audience_co_guest_description'), icon: $r('app.media.example_mic') },
]

export const advancedExamples: ExampleItem[] = [
  { id: ExampleID.coHost, title: $r('app.string.home_co_host_title'),
    description: $r('app.string.home_co_host_description'), icon: $r('app.media.example_link') },
  { id: ExampleID.pk, title: $r('app.string.home_battle_title'),
    description: $r('app.string.home_battle_description'), icon: $r('app.media.example_battle') },
  { id: ExampleID.deviceControl, title: $r('app.string.home_device_control_title'),
    description: $r('app.string.home_device_control_description'), icon: $r('app.media.example_devices') },
  { id: ExampleID.basicBeauty, title: $r('app.string.home_basic_beauty_title'),
    description: $r('app.string.home_basic_beauty_description'), icon: $r('app.media.example_sparkle') },
  { id: ExampleID.audioEffect, title: $r('app.string.home_audio_effect_title'),
    description: $r('app.string.home_audio_effect_description'), icon: $r('app.media.example_audio') },
  { id: ExampleID.backgroundMusic, title: $r('app.string.home_background_music_title'),
    description: $r('app.string.home_background_music_description'), icon: $r('app.media.example_music') },
  { id: ExampleID.barrage, title: $r('app.string.home_barrage_title'),
    description: $r('app.string.home_barrage_description'), icon: $r('app.media.example_chat') },
  { id: ExampleID.like, title: $r('app.string.home_like_title'),
    description: $r('app.string.home_like_description'), icon: $r('app.media.example_heart') },
  { id: ExampleID.gift, title: $r('app.string.home_gift_title'),
    description: $r('app.string.home_gift_description'), icon: $r('app.media.example_gift') },
  { id: ExampleID.audienceManagement, title: $r('app.string.home_audience_management_title'),
    description: $r('app.string.home_audience_management_description'), icon: $r('app.media.example_users') },
  { id: ExampleID.liveStatistics, title: $r('app.string.home_live_statistics_title'),
    description: $r('app.string.home_live_statistics_description'), icon: $r('app.media.example_chart') },
]

export const examples: ExampleItem[] = basicExamples.concat(advancedExamples)

export function titleOf(id: ExampleID): Resource {
  return examples.find(item => item.id === id)?.title ?? $r('app.string.home_title')
}
