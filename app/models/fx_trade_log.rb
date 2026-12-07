# FX戦略の実行ログ。admin画面(/admin/resources/fx_trade_log)で閲覧できる。
# strategy: ny_rollover_dip / goto_bi_fixing / dip_bounce
# event: start(手動起動時等) / daily_open(dip_bounceの当日始値記録) / entry / close / error
# reason: close時のみ time_exit(時刻決済) / stop_loss(損切り) / handoff(優先戦略への明け渡し決済)
# margin: close時のみ、決済直後に取得したFX取引余力(availableAmount)
# loss_gain: close時のみ、entryとcloseの価格差 x サイズで計算した決済損益(円、符号あり)
class FxTradeLog < ApplicationRecord
  EVENT_LABELS = {
    'start' => '起動',
    'daily_open' => '始値記録',
    'entry' => 'エントリー',
    'close' => '決済',
    'error' => 'エラー'
  }.freeze

  REASON_LABELS = {
    'time_exit' => '時刻決済',
    'stop_loss' => '損切り',
    'handoff' => '明け渡し決済',
    'holding' => '保有継続',
    'disabled' => '停止中',
    'already_closed' => '決済済み(重複)',
    'already_entered' => '発注済み(重複)',
    'not_entry_time' => 'エントリー時刻外',
    'no_day_open' => '始値未取得',
    'no_price' => '価格取得失敗',
    'rsi_unfavorable' => 'RSI不良(見送り)',
    'regime_unknown' => 'フィルター値未取得'
  }.freeze

  # 当日・その戦略の「決済が済んでいないentry」を返す(=現在保有中とみなす)
  def self.open_entry(strategy, trade_date: Date.current)
    entry = find_by(trade_date:, strategy:, event: 'entry')
    return nil unless entry

    exists?(trade_date:, strategy:, event: 'close') ? nil : entry
  end

  # entryのside(BUY/SELL)から見た値幅 x sizeで決済損益(円)を出す。
  # 値がどちらか欠けている(API取得失敗等)場合は記録しない(nil)。
  def self.calc_loss_gain(entry, close_price)
    return nil unless entry&.price && close_price && entry.size

    entry_price = entry.price.to_f
    diff = entry.side == 'SELL' ? entry_price - close_price.to_f : close_price.to_f - entry_price
    diff * entry.size
  end

  # ブローカー側に、このアプリの想定(当日のopen_entry)と矛盾する建玉が見つかった時、
  # side・sizeが一致し、まだcloseイベントが記録されていない直近のentryを探す
  # (「どの戦略のいつのエントリーが決済されずに残っているか」を人間が確認できるようにする
  # ための診断用。例: 週末を挟んでタイムアウト決済が失敗し続け、ブローカー側に建玉が
  # 残ったまま新しい日付のエントリーが次々に失敗する、という事故の原因特定に使う)。
  # exclude_id: 呼び出し元がこの判定の直前に二重発注防止用の予約行(claim)を作っている場合、
  # その行自体(まだcloseされていないのは当然)を誤って「決済漏れ」と検出しないよう除外する
  def self.find_orphaned_entry(side:, size:, exclude_id: nil)
    scope = where(event: 'entry', side:, size:)
    scope = scope.where.not(id: exclude_id) if exclude_id
    scope.order(trade_date: :desc, created_at: :desc)
         .find { |e| !exists?(trade_date: e.trade_date, strategy: e.strategy, event: 'close') }
  end

  def event_label
    EVENT_LABELS.fetch(event, event)
  end

  def reason_label
    return nil if reason.blank?

    REASON_LABELS.fetch(reason, reason)
  end
end
