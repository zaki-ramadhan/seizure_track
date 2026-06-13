const admin = require("firebase-admin");
const args = process.argv.slice(2);
const cliProjectId = args.find(arg => arg.startsWith("--project="))?.split("=")[1];
const projectId = cliProjectId || process.env.GCP_PROJECT;

try {
  if (projectId) {
    admin.initializeApp({
      projectId: projectId
    });
  } else {
    admin.initializeApp();
  }
} catch (e) {
  console.warn("initializeApp failed, trying with default configuration:", e.message);
  admin.initializeApp({
    credential: admin.credential.applicationDefault()
  });
}

const db = admin.firestore();

const guideSteps = [
  {
    id: "guide-1",
    number: 1,
    title: "Baringkan anak pada tempat aman",
    description: "Pindahkan benda keras atau tajam di sekitar anak agar tidak melukai tubuhnya saat kejang berlangsung.",
    mediaAssets: []
  },
  {
    id: "guide-2",
    number: 2,
    title: "Miringkan kepala ke salah satu sisi",
    description: "Posisi miring membantu jalan napas tetap terbuka dan mengurangi risiko tersedak saat ada air liur atau muntah.",
    mediaAssets: []
  },
  {
    id: "guide-3",
    number: 3,
    title: "Longgarkan pakaian yang ketat",
    description: "Terutama di sekitar leher agar anak lebih nyaman dan pernapasan tidak terganggu.",
    mediaAssets: []
  },
  {
    id: "guide-4",
    number: 4,
    title: "Jangan masukkan benda apa pun ke dalam mulut anak",
    description: "Hindari sendok, jari, kain, empeng, atau obat oral saat kejang masih berlangsung karena berisiko menyumbat jalan napas.",
    mediaAssets: []
  },
  {
    id: "guide-5",
    number: 5,
    title: "Jangan menahan gerakan kejang",
    description: "Hindari memegangi atau menahan tubuh anak secara paksa saat kejang, biarkan kejang selesai dengan sendirinya sambil terus diawasi.",
    mediaAssets: []
  },
  {
    id: "guide-6",
    number: 6,
    title: "Catat waktu mulai kejang",
    description: "Perhatikan jam dan catat durasi kejang, suhu tubuh, serta gejala lain untuk dilaporkan ke dokter jika perlu.",
    mediaAssets: []
  },
  {
    id: "guide-7",
    number: 7,
    title: "Hubungi tenaga kesehatan jika kejang > 5 menit",
    description: "Jika kejang berlangsung lebih dari 5 menit, segera bawa anak ke fasilitas pelayanan kesehatan terdekat.",
    mediaAssets: []
  }
];

const educationTopics = [
  {
    id: "topic-definition",
    tabLabel: "Pengertian",
    title: "Apa itu Kejang Demam?",
    description: "Kejang demam adalah kejang yang terjadi saat suhu tubuh anak meningkat akibat demam, dan paling sering terjadi pada usia 6 bulan sampai 5 tahun.",
    highlightTitle: "Hal yang Perlu Diketahui",
    bullets: [
      "Umumnya berlangsung singkat dan berhenti sendiri.",
      "Sering terjadi pada anak yang sebelumnya tampak sehat.",
      "Tetap perlu dipantau agar penanganan awal dilakukan dengan tepat."
    ],
    mediaAssets: [
      {
        id: "asset-def-video",
        typeKey: "video",
        videoUrl: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
        videoLabel: "Video Pengertian Kejang Demam"
      }
    ]
  },
  {
    id: "topic-causes",
    tabLabel: "Penyebab",
    title: "Apa yang memicu kejang demam?",
    description: "Kejang demam biasanya dipicu oleh kenaikan suhu tubuh yang cepat, terutama saat anak sedang mengalami infeksi seperti flu, radang tenggorokan, atau infeksi telinga.",
    highlightTitle: "Pemicu yang Sering Ditemui",
    bullets: [
      "Demam tinggi yang muncul mendadak.",
      "Infeksi virus atau bakteri pada anak.",
      "Riwayat kejang demam pada keluarga dapat meningkatkan risiko."
    ],
    mediaAssets: [
      {
        id: "asset-causes-video",
        typeKey: "video",
        videoUrl: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4",
        videoLabel: "Video Penyebab Kejang Demam"
      }
    ]
  },
  {
    id: "topic-symptoms",
    tabLabel: "Tanda Gejala",
    title: "Tanda yang perlu dikenali orang tua",
    description: "Anak bisa tampak kaku, mata mendelik, tubuh tersentak, dan tidak responsif beberapa saat ketika kejang berlangsung.",
    highlightTitle: "Gejala yang Sering Muncul",
    bullets: [
      "Tubuh kaku atau bergerak tersentak berulang.",
      "Tatapan kosong atau mata mendelik ke atas.",
      "Setelah kejang, anak bisa tampak lemas atau mengantuk."
    ],
    mediaAssets: [
      {
        id: "asset-symptoms-video",
        typeKey: "video",
        videoUrl: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4",
        videoLabel: "Video Tanda Gejala Kejang"
      }
    ]
  }
];

const reminders = [
  {
    id: "reminder-tip",
    title: "Tips Harian",
    description: "Simpan catatan suhu tubuh dan durasi kejadian bila kejang muncul kembali.",
    timeLabel: "Baca sekarang",
    typeKey: "tip"
  }
];

async function seed() {
  console.log("Starting Firestore Database Seeding via Firebase CLI...");
  
  try {
    const batch = db.batch();
    
    console.log("Preparing guide_steps...");
    const guidesQuery = await db.collection("guide_steps").get();
    for (const doc of guidesQuery.docs) {
      batch.delete(doc.ref);
    }
    for (const step of guideSteps) {
      batch.set(db.collection("guide_steps").doc(step.id), step);
    }

    console.log("Preparing education_topics...");
    const topicsQuery = await db.collection("education_topics").get();
    for (const doc of topicsQuery.docs) {
      batch.delete(doc.ref);
    }
    for (const topic of educationTopics) {
      batch.set(db.collection("education_topics").doc(topic.id), topic);
    }

    console.log("Preparing reminders...");
    const remindersQuery = await db.collection("reminders").get();
    for (const doc of remindersQuery.docs) {
      batch.delete(doc.ref);
    }
    for (const reminder of reminders) {
      batch.set(db.collection("reminders").doc(reminder.id), reminder);
    }

    await batch.commit();
    console.log("Database successfully seeded!");
  } catch (error) {
    console.error("Error during database seeding:", error);
    process.exit(1);
  }
}

seed();
