#!/usr/bin/env node
/**
 * Tạo dữ liệu demo 2 tuần cho TÀI KHOẢN DEMO (không dùng cho tài khoản thật).
 *
 *   node seed_demo.js --email demo.nhom02@gmail.com [--clear] [--no-challenge]
 *
 * - Tài khoản phải được tạo trước trong app (Đăng ký) để có uid.
 * - Chỉ chạy với email có chữ "demo" để tránh ghi nhầm vào tài khoản thật.
 * - --clear: xóa meals/favorites/challenges cũ của tài khoản demo trước khi tạo.
 * - Tuần trước: 6 ngày có ghi nhận (đủ dữ liệu), 5 đồ uống nhiều đường.
 * - Tuần này: các ngày từ thứ Hai đến hôm nay (giờ Việt Nam).
 * - Thử thách: 2 tuần trước + tuần trước "completed" (streak 2),
 *   tuần này "tối đa 3 ly đồ uống nhiều đường" đang diễn ra.
 *
 * Service account đọc qua GOOGLE_APPLICATION_CREDENTIALS (không commit file này).
 */
const path = require('path');
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, Timestamp, FieldValue } = require('firebase-admin/firestore');

const args = process.argv.slice(2);
const email = (args[args.indexOf('--email') + 1] || '').trim();
const clear = args.includes('--clear');
const withChallenge = !args.includes('--no-challenge');

if (!email || args.indexOf('--email') === -1) {
  console.error('Thiếu --email <email tài khoản demo>');
  process.exit(1);
}
if (!email.toLowerCase().includes('demo')) {
  console.error('Từ chối: chỉ chạy với email tài khoản demo (email phải chứa chữ "demo").');
  process.exit(1);
}
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Thiếu biến môi trường GOOGLE_APPLICATION_CREDENTIALS.');
  process.exit(1);
}

initializeApp({ credential: applicationDefault() });
const db = getFirestore();

// ---------------------------------------------------------------------------
// Giờ Việt Nam (UTC+7, không có giờ mùa hè)
// ---------------------------------------------------------------------------
const VN_OFFSET_MS = 7 * 3600 * 1000;
const DAY_MS = 24 * 3600 * 1000;

/** Ngày thứ Hai (giờ VN) của tuần chứa thời điểm `date`, trả về {y, m, d}. */
function vnMondayOf(date) {
  const wall = new Date(date.getTime() + VN_OFFSET_MS); // dùng getUTC* như giờ VN
  const weekday = (wall.getUTCDay() + 6) % 7; // Monday = 0
  const monday = new Date(Date.UTC(wall.getUTCFullYear(), wall.getUTCMonth(), wall.getUTCDate()) - weekday * DAY_MS);
  return monday;
}

/** Thời điểm UTC của ngày (Date UTC 00:00 đại diện ngày VN) + giờ phút VN. */
function vnInstant(vnDay, hour, minute) {
  return new Date(vnDay.getTime() + (hour * 60 + minute) * 60000 - VN_OFFSET_MS);
}

function dateKey(vnDay) {
  return vnDay.toISOString().slice(0, 10);
}

// ---------------------------------------------------------------------------
// Danh mục món (mức độ + mã gợi ý lấy từ thư viện tips.json)
// ---------------------------------------------------------------------------
const tipsByCode = Object.fromEntries(
  require(path.join(__dirname, '..', 'seed_tips', 'tips.json')).map((t) => [t.code, t]),
);

const L = (sugar, fat, carb, veg, protein, energy) => ({ sugar, fat, carb, veg, protein, energy });
const DISHES = {
  milkTea: { name: 'Trà sữa trân châu', category: 'drink', levels: L('high', 'medium', 'high', 'low', 'low', 'high'), note: 'Trà sữa có trân châu đường đen', tips: ['less_sugar_drink', 'skip_topping'] },
  milkCoffee: { name: 'Cà phê sữa đá', category: 'drink', levels: L('high', 'medium', 'low', 'low', 'low', 'medium'), note: 'Cà phê pha sữa đặc', tips: ['less_condensed_milk_coffee'] },
  icedTea: { name: 'Trà đá', category: 'drink', levels: L('low', 'low', 'low', 'low', 'low', 'low'), note: 'Trà xanh pha loãng với đá', tips: [] },
  peachTea: { name: 'Trà đào ít đường', category: 'drink', levels: L('medium', 'low', 'medium', 'low', 'low', 'medium'), note: 'Trà đào có miếng đào', tips: ['unsweetened_tea'] },
  pho: { name: 'Phở bò', category: 'main_dish', levels: L('low', 'medium', 'high', 'medium', 'high', 'high'), note: 'Bánh phở, thịt bò, hành, rau thơm', tips: ['skim_broth_fat'] },
  comTam: { name: 'Cơm tấm sườn', category: 'main_dish', levels: L('low', 'high', 'high', 'low', 'high', 'high'), note: 'Cơm tấm, sườn nướng, mỡ hành', tips: ['half_rice', 'add_vegetables'] },
  bunCha: { name: 'Bún chả', category: 'main_dish', levels: L('medium', 'high', 'high', 'medium', 'high', 'high'), note: 'Bún, chả nướng, rau sống', tips: ['sauce_on_side'] },
  banhMi: { name: 'Bánh mì thịt', category: 'main_dish', levels: L('low', 'medium', 'high', 'low', 'medium', 'medium'), note: 'Bánh mì kẹp thịt, pate', tips: ['add_vegetables'] },
  boiledChicken: { name: 'Cơm gà luộc + canh rau', category: 'main_dish', levels: L('low', 'low', 'high', 'high', 'high', 'medium'), note: 'Cơm, gà luộc, canh rau cải', tips: ['keep_good_choice'] },
  friedChicken: { name: 'Gà rán', category: 'main_dish', levels: L('low', 'high', 'medium', 'low', 'high', 'high'), note: 'Đùi gà chiên giòn', tips: ['swap_fried_to_boiled', 'pair_fried_with_veg'] },
  salad: { name: 'Salad ức gà', category: 'main_dish', levels: L('low', 'low', 'low', 'high', 'high', 'low'), note: 'Rau xà lách, ức gà, cà chua', tips: ['keep_good_choice'] },
  che: { name: 'Chè thập cẩm', category: 'dessert', levels: L('high', 'medium', 'high', 'low', 'low', 'medium'), note: 'Chè đậu, thạch, nước cốt dừa', tips: ['fruit_for_dessert', 'share_dessert'] },
  fruit: { name: 'Trái cây', category: 'dessert', levels: L('medium', 'low', 'medium', 'medium', 'low', 'low'), note: 'Đĩa trái cây tươi', tips: [] },
  banhTrang: { name: 'Bánh tráng trộn', category: 'snack', levels: L('medium', 'medium', 'high', 'low', 'low', 'medium'), note: 'Bánh tráng, trứng cút, khô bò', tips: ['small_snack_portion'] },
};

function item(key) {
  const d = DISHES[key];
  return {
    name: d.name,
    category: d.category,
    levels: d.levels,
    short_note: d.note,
    confidence: 'high',
    tips: d.tips
      .filter((code) => tipsByCode[code])
      .map((code) => ({ code, title: tipsByCode[code].title, content: tipsByCode[code].content })),
  };
}

// [ngày trong tuần 0..6, bữa, giờ, phút, cách nhập, các món]
const LAST_WEEK = [
  [0, 'breakfast', 7, 15, 'photo', ['banhMi', 'milkCoffee']],
  [0, 'lunch', 12, 0, 'photo', ['comTam']],
  [0, 'dinner', 19, 0, 'manual', ['boiledChicken']],
  [1, 'breakfast', 7, 30, 'photo', ['pho']],
  [1, 'lunch', 12, 10, 'photo', ['bunCha', 'milkTea']],
  [1, 'dinner', 18, 45, 'relog', ['salad']],
  [2, 'lunch', 11, 50, 'relog', ['comTam']],
  [2, 'snack', 15, 30, 'menu', ['milkTea']],
  [2, 'dinner', 19, 15, 'manual', ['boiledChicken']],
  [4, 'breakfast', 7, 0, 'relog', ['banhMi']],
  [4, 'lunch', 12, 20, 'photo', ['friedChicken', 'icedTea']],
  [4, 'dinner', 19, 30, 'photo', ['pho']],
  [4, 'snack', 21, 0, 'photo', ['che']],
  [5, 'lunch', 12, 30, 'photo', ['bunCha', 'milkCoffee']],
  [5, 'dinner', 18, 30, 'relog', ['salad']],
  [5, 'snack', 16, 0, 'manual', ['banhTrang']],
  [6, 'breakfast', 8, 0, 'relog', ['pho']],
  [6, 'lunch', 12, 0, 'relog', ['boiledChicken']],
  [6, 'snack', 15, 0, 'menu', ['milkTea']],
];

const THIS_WEEK = [
  [0, 'breakfast', 7, 20, 'photo', ['banhMi', 'peachTea']],
  [0, 'lunch', 12, 0, 'photo', ['boiledChicken']],
  [0, 'dinner', 19, 0, 'relog', ['salad']],
  [1, 'breakfast', 7, 10, 'relog', ['pho']],
  [1, 'lunch', 12, 15, 'photo', ['comTam', 'icedTea']],
  [1, 'snack', 15, 30, 'photo', ['milkCoffee']],
  [2, 'lunch', 12, 0, 'relog', ['boiledChicken']],
  [2, 'dinner', 19, 0, 'manual', ['salad', 'fruit']],
  [3, 'breakfast', 7, 30, 'relog', ['banhMi']],
  [3, 'lunch', 12, 30, 'photo', ['bunCha']],
  [4, 'lunch', 12, 0, 'relog', ['pho']],
  [5, 'lunch', 12, 0, 'relog', ['boiledChicken']],
  [6, 'lunch', 12, 0, 'relog', ['salad']],
];

async function deleteCollection(ref) {
  const snap = await ref.get();
  const chunks = [];
  for (let i = 0; i < snap.docs.length; i += 400) chunks.push(snap.docs.slice(i, i + 400));
  for (const chunk of chunks) {
    const batch = db.batch();
    chunk.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
  }
  return snap.size;
}

function countSugary(plan) {
  return plan
    .flatMap((p) => p.items)
    .filter((k) => DISHES[k].category === 'drink' && DISHES[k].levels.sugar === 'high').length;
}

async function main() {
  const user = await getAuth().getUserByEmail(email);
  const uid = user.uid;
  const userRef = db.collection('users').doc(uid);
  console.log(`Tài khoản demo: ${email} (uid ${uid})`);

  if (clear) {
    for (const sub of ['meals', 'favorites', 'challenges']) {
      const n = await deleteCollection(userRef.collection(sub));
      console.log(`  Đã xóa ${n} document trong ${sub}`);
    }
  }

  const now = new Date();
  const thisMonday = vnMondayOf(now);
  const lastMonday = new Date(thisMonday.getTime() - 7 * DAY_MS);
  const twoWeeksAgo = new Date(thisMonday.getTime() - 14 * DAY_MS);

  // Hồ sơ: bỏ qua onboarding cho tài khoản demo
  await userRef.set({
    display_name: user.displayName || 'An',
    birth_year: 2004,
    age_confirmed: true,
    goal: 'weight_loss',
    baseline: { sugary_drinks_per_week: 5, eat_out_per_week: 8 },
    reminders: { enabled: true, times: ['07:30', '11:45', '18:30'] },
    theme_mode: 'system',
    created_at: FieldValue.serverTimestamp(),
    updated_at: FieldValue.serverTimestamp(),
  }, { merge: true });

  const plan = [
    ...LAST_WEEK.map(([day, type, h, m, method, items]) => ({ at: vnInstant(new Date(lastMonday.getTime() + day * DAY_MS), h, m), type, method, items })),
    ...THIS_WEEK.map(([day, type, h, m, method, items]) => ({ at: vnInstant(new Date(thisMonday.getTime() + day * DAY_MS), h, m), type, method, items })),
  ].filter((p) => p.at < now); // không tạo bữa ở tương lai

  const favorites = {};
  let batch = db.batch();
  let ops = 0;
  for (const p of plan) {
    batch.set(userRef.collection('meals').doc(), {
      eaten_at: Timestamp.fromDate(p.at),
      meal_type: p.type,
      input_method: p.method,
      items: p.items.map(item),
      user_edited: false,
      is_deleted: false,
      deleted_at: null,
      created_at: Timestamp.fromDate(p.at),
      updated_at: Timestamp.fromDate(p.at),
    });
    for (const key of p.items) {
      const fav = favorites[key] || { count: 0, last: p.at };
      fav.count += 1;
      if (p.at > fav.last) fav.last = p.at;
      favorites[key] = fav;
    }
    if (++ops >= 400) { await batch.commit(); batch = db.batch(); ops = 0; }
  }

  for (const [key, fav] of Object.entries(favorites)) {
    const d = DISHES[key];
    const id = `f_${d.name.trim().toLowerCase().replace(/\s+/g, '_').replace(/\//g, '-')}_${d.category}`;
    batch.set(userRef.collection('favorites').doc(id), {
      name: d.name,
      category: d.category,
      levels: d.levels,
      use_count: fav.count,
      last_used_at: Timestamp.fromDate(fav.last),
    });
  }

  if (withChallenge) {
    const thisWeekSugary = plan
      .filter((p) => p.at >= vnInstant(thisMonday, 0, 0))
      .flatMap((p) => p.items)
      .filter((k) => DISHES[k].category === 'drink' && DISHES[k].levels.sugar === 'high').length;
    const challenges = [
      { week: twoWeeksAgo, type: 'veg_meals', target: 5, progress: 6, status: 'completed' },
      { week: lastMonday, type: 'veg_meals', target: 5, progress: 9, status: 'completed' },
      { week: thisMonday, type: 'max_sugary_drinks', target: 3, progress: thisWeekSugary, status: 'active' },
    ];
    for (const c of challenges) {
      const key = dateKey(c.week);
      batch.set(userRef.collection('challenges').doc(key), {
        type: c.type,
        week_start: key,
        target: c.target,
        progress: c.progress,
        status: c.status,
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
      });
    }
  }
  await batch.commit();

  const lastWeekPlan = plan.filter((p) => p.at < vnInstant(thisMonday, 0, 0));
  console.log(`Đã tạo ${plan.length} bữa ăn (tuần trước ${lastWeekPlan.length}, `
    + `${countSugary(lastWeekPlan)} đồ uống nhiều đường), ${Object.keys(favorites).length} món hay ăn.`);
}

main().catch((err) => {
  console.error(err.message || err);
  process.exit(1);
});
