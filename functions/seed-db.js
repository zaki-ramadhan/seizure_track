const fs = require('fs');
const https = require('https');
const path = require('path');
const os = require('os');
const { execSync } = require('child_process');

const projectId = "seizure-track-969";

// Data definitions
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

// Helper to convert JS object to Firestore REST fields structure
function toFirestoreValue(val) {
  if (typeof val === 'string') {
    return { stringValue: val };
  }
  if (typeof val === 'number') {
    if (Number.isInteger(val)) {
      return { integerValue: val.toString() };
    } else {
      return { doubleValue: val };
    }
  }
  if (typeof val === 'boolean') {
    return { booleanValue: val };
  }
  if (Array.isArray(val)) {
    return { arrayValue: { values: val.map(toFirestoreValue) } };
  }
  if (val === null) {
    return { nullValue: "NULL_VALUE" };
  }
  if (typeof val === 'object') {
    const fields = {};
    for (const k of Object.keys(val)) {
      fields[k] = toFirestoreValue(val[k]);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(val) };
}

// Helper for https requests
function httpRequest(options, postData = null) {
  return new Promise((resolve, reject) => {
    const req = https.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          resolve(data ? JSON.parse(data) : {});
        } else {
          reject(new Error(`Status ${res.statusCode}: ${data}`));
        }
      });
    });
    req.on('error', (e) => reject(e));
    if (postData) {
      req.write(postData);
    }
    req.end();
  });
}

async function seed() {
  try {
    console.log("Refreshing Firebase CLI credentials...");
    try {
      execSync('firebase projects:list', { stdio: 'ignore' });
      console.log("Token refreshed via Firebase CLI.");
    } catch (e) {
      console.warn("Could not refresh token via CLI command, attempting to use existing token:", e.message);
    }

    // Load config
    let configPath = path.join(os.homedir(), '.config', 'configstore', 'firebase-tools.json');
    if (!fs.existsSync(configPath)) {
      configPath = path.join(process.env.APPDATA || '', 'configstore', 'firebase-tools.json');
    }

    if (!fs.existsSync(configPath)) {
      console.error(`Config file not found at ${configPath}`);
      process.exit(1);
    }

    const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    const accessToken = config.tokens?.access_token;
    if (!accessToken) {
      console.error("No access token found in config.");
      process.exit(1);
    }

    // Seeding collections
    const collections = [
      { name: "guide_steps", data: guideSteps },
      { name: "education_topics", data: educationTopics },
      { name: "reminders", data: reminders }
    ];

    for (const coll of collections) {
      console.log(`\nProcessing collection: ${coll.name}...`);

      // 1. List and Delete existing
      console.log(`Listing existing documents in ${coll.name}...`);
      const listUrl = `/v1/projects/${projectId}/databases/(default)/documents/${coll.name}`;
      let existingDocs = [];
      try {
        const listRes = await httpRequest({
          hostname: 'firestore.googleapis.com',
          path: listUrl,
          method: 'GET',
          headers: { 'Authorization': `Bearer ${accessToken}` }
        });
        if (listRes.documents) {
          existingDocs = listRes.documents;
        }
      } catch (e) {
        console.warn(`Could not list ${coll.name} (it might be empty):`, e.message);
      }

      console.log(`Found ${existingDocs.length} documents to delete.`);
      for (const doc of existingDocs) {
        // Ensure leading slash and prefix with /v1
        const docPath = doc.name.startsWith('/') ? doc.name : '/' + doc.name;
        console.log(`Deleting: ${docPath}...`);
        await httpRequest({
          hostname: 'firestore.googleapis.com',
          path: `/v1${docPath}`,
          method: 'DELETE',
          headers: { 'Authorization': `Bearer ${accessToken}` }
        });
      }

      // 2. Write new
      console.log(`Writing ${coll.data.length} new documents to ${coll.name}...`);
      for (const item of coll.data) {
        const docId = item.id;
        const firestoreFields = {};
        for (const k of Object.keys(item)) {
          firestoreFields[k] = toFirestoreValue(item[k]);
        }
        const body = JSON.stringify({ fields: firestoreFields });

        const patchUrl = `/v1/projects/${projectId}/databases/(default)/documents/${coll.name}/${docId}`;
        console.log(`Writing: ${coll.name}/${docId}...`);
        await httpRequest({
          hostname: 'firestore.googleapis.com',
          path: patchUrl,
          method: 'PATCH',
          headers: {
            'Authorization': `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
            'Content-Length': Buffer.byteLength(body)
          }
        }, body);
      }
    }

    console.log("\nDatabase successfully seeded via REST API!");
  } catch (e) {
    console.error("Error during seeding:", e.message);
    process.exit(1);
  }
}

seed();
