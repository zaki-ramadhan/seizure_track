const admin = require("firebase-admin");
const {logger} = require("firebase-functions");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {setGlobalOptions} = require("firebase-functions/v2");

admin.initializeApp();
setGlobalOptions({region: "asia-southeast2", maxInstances: 1});

const db = admin.firestore();
const APP_TIME_ZONE = "Asia/Jakarta";
const USERS_COLLECTION = "users";
const DELIVERIES_COLLECTION = "notification_deliveries";
const NOTIFICATION_COLOR = "#2AA6B6";
const NOTIFICATIONS_ROUTE = "/notifications";
const MEDICINE_CHANNEL_ID = "medicine_schedule_channel";
const CHECKUP_CHANNEL_ID = "checkup_schedule_channel";

exports.dispatchDueCareReminders = onSchedule(
  {
    schedule: "every 1 minutes",
    timeZone: APP_TIME_ZONE,
  },
  async () => {
    const nowParts = getJakartaNowParts(new Date());
    const usersSnapshot = await db
      .collection(USERS_COLLECTION)
      .where("role", "==", "user")
      .get();

    let dispatchedCount = 0;
    for (const userDoc of usersSnapshot.docs) {
      const userData = userDoc.data() || {};
      const schedules = Array.isArray(userData.careSchedules)
        ? userData.careSchedules
        : [];

      for (const schedule of schedules) {
        if (!schedule || typeof schedule !== "object") {
          continue;
        }

        const typeKey = String(schedule.typeKey || "").trim();
        if (typeKey === "checkup") {
          if (!isDueCheckup(schedule, nowParts.minuteKey)) {
            continue;
          }
        } else if (typeKey === "medicine") {
          if (!isDueMedicine(schedule, nowParts.minuteKey, nowParts.timeKey)) {
            continue;
          }
        } else {
          continue;
        }

        const didSend = await dispatchScheduleToUser({
          userId: userDoc.id,
          userData,
          schedule,
          minuteKey: nowParts.minuteKey,
        });
        if (didSend) {
          dispatchedCount += 1;
        }
      }
    }

    logger.info("dispatchDueCareReminders completed", {
      dispatchedCount,
      minuteKey: nowParts.minuteKey,
      scannedUsers: usersSnapshot.size,
    });
  },
);

async function dispatchScheduleToUser({userId, userData, schedule, minuteKey}) {
  const deliveryId = buildDeliveryId(schedule, minuteKey);
  const deliveryRef = db.collection(DELIVERIES_COLLECTION).doc(deliveryId);
  const childName = findChildName(userData.childProfiles, schedule.childId);
  const pushTokens = getDevicePushTokens(userData.devicePushTokens);
  const {title, body, channelId} = buildReminderMessage({schedule, childName});

  try {
    await deliveryRef.create({
      userId,
      scheduleId: String(schedule.id || ""),
      childId: String(schedule.childId || ""),
      typeKey: String(schedule.typeKey || ""),
      minuteKey,
      title,
      body,
      tokenCount: pushTokens.length,
      tokenTargets: pushTokens.map(maskToken),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      status: pushTokens.length > 0 ? "pending" : "no_tokens",
    });
  } catch (error) {
    if (error.code === 6 || error.code === "already-exists") {
      return false;
    }
    throw error;
  }

  if (pushTokens.length === 0) {
    return false;
  }

  const message = {
    tokens: pushTokens,
    notification: {
      title,
      body,
    },
    data: {
      route: NOTIFICATIONS_ROUTE,
      typeKey: String(schedule.typeKey || ""),
      scheduleId: String(schedule.id || ""),
      childId: String(schedule.childId || ""),
      occurrenceMinuteKey: minuteKey,
      title,
      body,
    },
    android: {
      priority: "high",
      notification: {
        channelId,
        icon: "notification_icon",
        color: NOTIFICATION_COLOR,
      },
    },
    apns: {
      payload: {
        aps: {
          sound: "default",
        },
      },
    },
  };

  try {
    const response = await admin.messaging().sendEachForMulticast(message);
    const invalidTokens = [];
    const tokenResults = response.responses.map((result, index) => {
      const errorCode = String(result.error?.code || "").trim();
      const errorMessage = String(result.error?.message || "").trim();
      if (!result.success && isInvalidRegistrationToken(result.error)) {
        invalidTokens.push(pushTokens[index]);
      }
      return {
        token: maskToken(pushTokens[index]),
        success: result.success,
        messageId: result.success ? String(result.messageId || "") : "",
        errorCode,
        errorMessage: errorMessage ? errorMessage.slice(0, 240) : "",
      };
    });

    if (invalidTokens.length > 0) {
      await db.collection(USERS_COLLECTION).doc(userId).set({
        devicePushTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
      }, {merge: true});
    }

    await deliveryRef.set({
      deliveredCount: response.successCount,
      failedCount: response.failureCount,
      invalidTokenCount: invalidTokens.length,
      invalidTokenTargets: invalidTokens.map(maskToken),
      tokenResults,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      status: response.successCount > 0 ? "sent" : "failed",
    }, {merge: true});

    return response.successCount > 0;
  } catch (error) {
    await deliveryRef.set({
      failedCount: pushTokens.length,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      status: "failed",
      transportError: String(error).slice(0, 240),
    }, {merge: true}).catch(() => {});
    logger.error("dispatchScheduleToUser failed", {
      userId,
      scheduleId: schedule.id,
      minuteKey,
      error: String(error),
    });
    return false;
  }
}

function getJakartaNowParts(now) {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: APP_TIME_ZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).formatToParts(now);

  const values = Object.fromEntries(
    parts
        .filter((part) => part.type !== "literal")
        .map((part) => [part.type, part.value]),
  );

  return {
    minuteKey: `${values.year}-${values.month}-${values.day}T${values.hour}:${values.minute}`,
    timeKey: `${values.hour}:${values.minute}`,
  };
}

function isDueCheckup(schedule, minuteKey) {
  const scheduledAtIso = String(schedule.scheduledAtIso || "").trim();
  return scheduledAtIso.slice(0, 16) === minuteKey;
}

function isDueMedicine(schedule, minuteKey, timeKey) {
  const reminderTimes = Array.isArray(schedule.reminderTimes)
    ? schedule.reminderTimes
    : [];
  if (!reminderTimes.some((item) => String(item).trim() === timeKey)) {
    return false;
  }

  const repeatStartDateIso = String(schedule.repeatStartDateIso || "").trim();
  const repeatEndDateIso = String(schedule.repeatEndDateIso || "").trim();
  if (!repeatStartDateIso || !repeatEndDateIso) {
    return true;
  }

  const currentDateKey = minuteKey.slice(0, 10);
  const startDateKey = repeatStartDateIso.slice(0, 10);
  const endDateKey = repeatEndDateIso.slice(0, 10);
  if (!currentDateKey || !startDateKey || !endDateKey) {
    return true;
  }
  return currentDateKey >= startDateKey && currentDateKey <= endDateKey;
}

function buildDeliveryId(schedule, minuteKey) {
  const typeKey = String(schedule.typeKey || "remote").trim() || "remote";
  const scheduleId = String(schedule.id || "").trim() || "unknown";
  return `${typeKey}-${scheduleId}-${minuteKey.replace(/[:]/g, "-")}`;
}

function findChildName(childProfiles, childId) {
  if (!Array.isArray(childProfiles)) {
    return "";
  }
  const match = childProfiles.find(
    (item) => item && String(item.id || "").trim() === String(childId || "").trim(),
  );
  return String(match?.name || "").trim();
}

function getDevicePushTokens(tokens) {
  if (!Array.isArray(tokens)) {
    return [];
  }
  return [...new Set(tokens
      .map((item) => String(item || "").trim())
      .filter((item) => item.length > 0))];
}

function buildReminderMessage({schedule, childName}) {
  const normalizedChildName = capitalizeWords(childName);
  if (String(schedule.typeKey || "").trim() === "checkup") {
    const title = normalizedChildName
      ? `Pengingat kontrol ${normalizedChildName}`
      : "Pengingat kontrol dokter";
    const scheduleTitle = String(schedule.title || "").trim().toLowerCase() || "kontrol dokter";
    const body = normalizedChildName
      ? `Jadwal ${scheduleTitle} untuk ${normalizedChildName} sudah waktunya.`
      : `Jadwal ${scheduleTitle} sudah waktunya.`;
    return {title, body, channelId: CHECKUP_CHANNEL_ID};
  }

  const medicineName = capitalizeFirst(String(schedule.medicineName || "").trim());
  const brandName = capitalizeFirst(String(schedule.brandName || "").trim());
  const dosage = String(schedule.dosage || "").trim();
  const title = normalizedChildName
    ? `Pengingat obat ${normalizedChildName}`
    : medicineName
      ? `Pengingat ${medicineName}`
      : "Pengingat konsumsi obat";
  const medicineLabel = medicineName || brandName || "obat sesuai jadwal";
  const brandFragment = brandName &&
      brandName.toLowerCase() !== medicineName.toLowerCase()
    ? ` dengan merek ${brandName}`
    : "";
  const dosageFragment = dosage ? ` sebanyak ${dosage}` : "";
  const body = normalizedChildName
    ? `Saatnya memberikan ${medicineLabel}${brandFragment}${dosageFragment} untuk ${normalizedChildName}.`
    : `Saatnya mengonsumsi ${medicineLabel}${brandFragment}${dosageFragment}.`;
  return {title, body, channelId: MEDICINE_CHANNEL_ID};
}

function capitalizeWords(value) {
  return String(value || "")
    .trim()
    .split(/\s+/)
    .filter(Boolean)
    .map(capitalizeFirst)
    .join(" ");
}

function capitalizeFirst(value) {
  const normalized = String(value || "").trim();
  if (!normalized) {
    return "";
  }
  return normalized.charAt(0).toUpperCase() + normalized.slice(1);
}

function maskToken(value) {
  const normalized = String(value || "").trim();
  if (!normalized) {
    return "";
  }
  if (normalized.length <= 14) {
    return normalized;
  }
  return `${normalized.slice(0, 6)}...${normalized.slice(-6)}`;
}

function isInvalidRegistrationToken(error) {
  const code = String(error?.code || "");
  return code === "messaging/registration-token-not-registered" ||
    code === "messaging/invalid-registration-token";
}
