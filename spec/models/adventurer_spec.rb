require 'rails_helper'

RSpec.describe Adventurer do
  subject(:adventurer) { create(:adventurer) }
  let(:stage) { StageMaster.find_by_key('shallow_cave') } # weak: meat, resist: plant, difficulty: 20

  describe '#total_power' do
    context '武器が未装備の場合' do
      it '防具のpowerのみが合計される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'cloth_robe', slot: 'armor', equipped: true)
        expect(adventurer.total_power(stage)).to eq(8) # cloth_robeのpower
      end
    end

    context '武器の属性がステージの弱点と一致する場合' do
      it '武器のpowerに1.5倍が適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'aqua_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(27) # 18 * 1.5
      end
    end

    context '武器の属性がステージの耐性と一致する場合' do
      it '武器のpowerに0.5倍が適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(9) # 18 * 0.5
      end
    end

    context '武器の属性が弱点・耐性どちらでもない場合' do
      it '武器のpowerがそのまま適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'wooden_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(10)
      end
    end

    context '武器・防具両方が装備されている場合' do
      it '両方のpowerが合計される(属性補正は武器のみ)' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'aqua_sword', slot: 'weapon', equipped: true)
        create(:adventurer_equipment, adventurer:, equipment_key: 'leather_armor', slot: 'armor', equipped: true)
        expect(adventurer.total_power(stage)).to eq(27 + 15)
      end
    end

    context '未装備の在庫があっても加算されない場合' do
      it 'equipped: falseの装備は無視される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: false)
        expect(adventurer.total_power(stage)).to eq(0)
      end
    end
  end

  describe '#record_challenge! / #challenges_remaining_today' do
    it '本日の挑戦が0件なら上限(3)がそのまま残る' do
      expect(adventurer.challenges_remaining_today).to eq(3)
    end

    it '挑戦するたびに1ずつ減る' do
      adventurer.record_challenge!
      adventurer.record_challenge!
      expect(adventurer.challenges_remaining_today).to eq(1)
    end

    it '上限に達すると0になる' do
      3.times { adventurer.record_challenge! }
      expect(adventurer.challenges_remaining_today).to eq(0)
    end

    it '前日の記録は本日にはカウントされない' do
      adventurer.update!(last_challenge_date: 1.day.ago.to_date, challenges_today: 3)
      expect(adventurer.challenges_remaining_today).to eq(3)
    end

    it '日付が変わった後に記録すると1にリセットされる' do
      adventurer.update!(last_challenge_date: 1.day.ago.to_date, challenges_today: 3)
      adventurer.record_challenge!
      expect(adventurer.challenges_today).to eq(1)
      expect(adventurer.last_challenge_date).to eq(Date.current)
    end

    it '別の冒険者の挑戦はカウントされない' do
      other = create(:adventurer)
      other.record_challenge!
      expect(adventurer.challenges_remaining_today).to eq(3)
    end
  end

  describe 'バリデーション' do
    it '同じユーザーが2人目の冒険者を作ろうとするとエラーになる' do
      second = build(:adventurer, user: adventurer.user)
      expect(second).not_to be_valid
      expect(second.errors[:user_id]).to be_present
    end
  end

  describe '#current_expedition / #expedition_pending?' do
    it '探索記録が無ければnil/falseを返す' do
      expect(adventurer.current_expedition).to be_nil
      expect(adventurer.expedition_pending?).to be false
    end

    it 'resolves_atが未来の探索があればpending扱いになる' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: true, reward_money: 100,
        dispatched_at: Time.current, resolves_at: 10.minutes.from_now
      )
      expect(adventurer.expedition_pending?).to be true
    end

    it 'resolves_atを過ぎた探索はpendingではない' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: true, reward_money: 100,
        dispatched_at: 11.minutes.ago, resolves_at: 1.minute.ago
      )
      expect(adventurer.expedition_pending?).to be false
    end

    it '複数件あれば最新(dispatched_atが一番新しい)ものを返す' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: true, reward_money: 100,
        dispatched_at: 1.hour.ago, resolves_at: 50.minutes.ago
      )
      latest = adventurer.adventurer_expeditions.create!(
        stage_key: 'dry_wasteland', success: false, reward_money: 0,
        dispatched_at: 1.minute.ago, resolves_at: 9.minutes.from_now
      )
      expect(adventurer.current_expedition).to eq(latest)
    end
  end
end
