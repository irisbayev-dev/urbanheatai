import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const ORGS0 = [
  { id: 'o1', name: ['Школа №64', '64-maktab', 'School No. 64'], type: 'school', district: 7, points: 1840, membersCount: 126, treesCount: 212, lat: 41.345, lng: 69.285 },
  { id: 'o2', name: ['ООО «Зелёный двор»', '«Yashil hovli» MChJ', 'Green Yard LLC'], type: 'company', district: 3, points: 1510, membersCount: 48, treesCount: 175, lat: 41.326, lng: 69.342 },
  { id: 'o3', name: ['Махалля «Навбахор»', '«Navbahor» mahallasi', 'Navbahor Mahalla'], type: 'mahalla', district: 5, points: 1290, membersCount: 210, treesCount: 140, lat: 41.286, lng: 69.205 },
  { id: 'o4', name: ['Лицей «Ёшлик»', '«Yoshlik» litseyi', 'Yoshlik Lyceum'], type: 'school', district: 8, points: 980, membersCount: 87, treesCount: 101, lat: 41.279, lng: 69.261 },
  { id: 'o5', name: ['Текстильная фабрика «Пахта»', '«Paxta» to‘qimachilik fabrikasi', 'Paxta Textile Factory'], type: 'company', district: 4, points: 760, membersCount: 64, treesCount: 83, lat: 41.228, lng: 69.223 },
  { id: 'o6', name: ['Колледж строительства', 'Qurilish kolleji', 'Construction College'], type: 'school', district: 9, points: 540, membersCount: 41, treesCount: 57, lat: 41.298, lng: 69.348 },
];

const EV0 = [
  { id: 'e1', date: '2026-12-06', district: 7, title: ['Мульчирование и утепление саженцев', 'Ko‘chatlarni mulchalash va isitish', 'Mulching and insulating saplings'], maxSpots: 20, currentSpots: 13, rewardDrops: 30 },
  { id: 'e2', date: '2026-12-13', district: 5, title: ['Сбор пластиковых крышек для значков', 'Nishonlar uchun plastik qopqoq yig‘ish', 'Collecting plastic caps for pins'], maxSpots: 30, currentSpots: 17, rewardDrops: 25 },
  { id: 'e3', date: '2026-12-20', district: 2, title: ['Побелка стволов и обрезка сухих веток', 'Tanalarni oqlash va quruq shoxlarni kesish', 'Whitewashing trunks and pruning dead wood'], maxSpots: 15, currentSpots: 6, rewardDrops: 30 },
  { id: 'e4', date: '2027-02-21', district: 4, title: ['Подготовка посадочных ям к весне', 'Bahorga ekish chuqurlarini tayyorlash', 'Digging planting pits for spring'], maxSpots: 25, currentSpots: 4, rewardDrops: 40 },
  { id: 'e5', date: '2027-03-07', district: 9, title: ['Весенний хашар: 200 деревьев', 'Bahorgi hashar: 200 daraxt', 'Spring hashar: 200 trees'], maxSpots: 80, currentSpots: 22, rewardDrops: 60 },
];

const POSTS0 = [
  {
    id: 'seed_post_1',
    authorName: 'Madina Yusupova',
    authorAvatar: 'peacock',
    district: 7,
    imageUrl: 'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=800&q=80',
    caption: 'Посадили 6 саженцев мелколистного вяза вдоль тротуара в Юнусабаде! Летом здесь будет настоящая тень 🌳',
    likesCount: 24,
    hoursAgo: 5,
    comments: [
      { id: 'seed_c_1', authorName: 'Aziz Karimov', text: 'Отличная работа! Полили с мульчой?' },
      { id: 'seed_c_2', authorName: 'Madina Yusupova', text: 'Да, замульчировали корой и опилками, держит влагу супер 👍' },
    ],
  },
  {
    id: 'seed_post_2',
    authorName: 'Aziz Karimov',
    authorAvatar: 'leopard',
    district: 3,
    imageUrl: 'https://images.unsplash.com/photo-1466692476868-aef1dfb1e735?auto=format&fit=crop&w=800&q=80',
    caption: 'Утренний уход и капельный полив молодых платанов в Мирзо-Улугбекском районе. За месяц +18 см прироста 💧🌱',
    likesCount: 19,
    hoursAgo: 12,
    comments: [
      { id: 'seed_c_3', authorName: 'Dilnoza Rahimova', text: 'Очень ухоженный ряд! В субботу придём помочь с прополкой.' },
    ],
  },
  {
    id: 'seed_post_3',
    authorName: 'Dilnoza Rahimova',
    authorAvatar: 'owl',
    district: 5,
    imageUrl: 'https://images.unsplash.com/photo-1502082553048-f009c37129b9?auto=format&fit=crop&w=800&q=80',
    caption: 'Наш двор в Чиланзаре год спустя после первого хашара: температура асфальта упала на 4.2 °C по замерам тепловой карты 🌿',
    likesCount: 41,
    hoursAgo: 28,
    comments: [
      { id: 'seed_c_4', authorName: 'Timur Ahmedov', text: 'Вот это результат До/После! Вдохновляет наш двор в Яккасарае.' },
    ],
  },
  {
    id: 'seed_post_4',
    authorName: 'Timur Ahmedov',
    authorAvatar: 'tree',
    district: 8,
    imageUrl: 'https://images.unsplash.com/photo-1591857177580-dc82b9ac4e1e?auto=format&fit=crop&w=800&q=80',
    caption: 'Подготовили лунки и компост для весенней высадки гледичии и тамарикса. Ждём волонтёров на выходных!',
    likesCount: 15,
    hoursAgo: 40,
    comments: [],
  },
];

async function main() {
  for (const o of ORGS0) {
    await prisma.territory.upsert({
      where: { id: o.id },
      update: { name: o.name, type: o.type, district: o.district, points: o.points, membersCount: o.membersCount, treesCount: o.treesCount, lat: o.lat, lng: o.lng },
      create: o,
    });
  }

  for (const e of EV0) {
    await prisma.volunteerEvent.upsert({
      where: { id: e.id },
      update: { title: e.title, district: e.district, date: e.date, maxSpots: e.maxSpots, currentSpots: e.currentSpots, rewardDrops: e.rewardDrops },
      create: e,
    });
  }

  const now = Date.now();
  for (const p of POSTS0) {
    await prisma.post.upsert({
      where: { id: p.id },
      update: {
        authorName: p.authorName,
        authorAvatar: p.authorAvatar,
        district: p.district,
        imageUrl: p.imageUrl,
        caption: p.caption,
      },
      create: {
        id: p.id,
        authorName: p.authorName,
        authorAvatar: p.authorAvatar,
        district: p.district,
        imageUrl: p.imageUrl,
        caption: p.caption,
        likesCount: p.likesCount,
        createdAt: new Date(now - p.hoursAgo * 3600 * 1000),
      },
    });
    for (const c of p.comments) {
      await prisma.postComment.upsert({
        where: { id: c.id },
        update: { authorName: c.authorName, text: c.text },
        create: { id: c.id, postId: p.id, authorName: c.authorName, text: c.text },
      });
    }
  }

  console.log('Seed completed: territories, volunteer events, and starter eco-feed posts are ready.');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
