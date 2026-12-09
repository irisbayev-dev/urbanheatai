import { PrismaClient } from '@prisma/client';
import fs from 'node:fs';
import path from 'node:path';

const prisma = new PrismaClient();

interface SchoolEntry {
  id: string;
  name: [string, string, string];
  type: string;
  district: number;
  lat: number;
  lng: number;
}

async function main() {
  // Remove any legacy mock/seed records while preserving all real user data
  await prisma.post.deleteMany({
    where: { id: { in: ['seed_post_1', 'seed_post_2', 'seed_post_3', 'seed_post_4'] } },
  });
  await prisma.volunteerEvent.deleteMany({
    where: { id: { in: ['e1', 'e2', 'e3', 'e4', 'e5'] } },
  });
  await prisma.territory.deleteMany({
    where: { id: { in: ['o1', 'o2', 'o3', 'o4', 'o5', 'o6'] } },
  });

  // Load real Tashkent schools from OpenStreetMap dataset
  const schoolsPath = path.resolve(process.cwd(), 'prisma/tashkent_schools.json');
  const schools: SchoolEntry[] = JSON.parse(fs.readFileSync(schoolsPath, 'utf8'));

  const existingIds = new Set(
    (await prisma.territory.findMany({ select: { id: true } })).map((t) => t.id)
  );

  const toCreate = schools.filter((s) => !existingIds.has(s.id));
  if (toCreate.length > 0) {
    await prisma.territory.createMany({
      data: toCreate.map((s) => ({
        id: s.id,
        name: s.name,
        type: s.type || 'school',
        district: s.district,
        points: 0,
        treesCount: 0,
        membersCount: 0,
        lat: s.lat,
        lng: s.lng,
      })),
      skipDuplicates: true,
    });
  }

  // Ensure general city chat room exists in DB
  await prisma.chatRoom.upsert({
    where: { id: 'c_all' },
    update: {},
    create: {
      id: 'c_all',
      title: ['Общий чат Ташкента', 'Toshkent umumiy chati', 'Tashkent general chat'],
      type: 'group',
      avatarId: 'tree',
    },
  });

  const totalTerritories = await prisma.territory.count();
  console.log(
    `Seed completed: ${toCreate.length} new schools added, ${totalTerritories} total territories in DB.`
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
