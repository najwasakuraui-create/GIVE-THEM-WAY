
// Lokasi model dari folder website
const MODEL_URL = "model/";

let model;
let webcam;
let ctx;
let running = false;
let animationId = null;

const canvas = document.getElementById("canvas");
const currentPose = document.getElementById("currentPose");
const labelContainer = document.getElementById("labelContainer");
const statusText = document.getElementById("status");

const startButton = document.getElementById("startButton");
const stopButton = document.getElementById("stopButton");

const gameFrame = document.querySelector(".game-box iframe");

let lastSentPose = "";
const CONFIDENCE_THRESHOLD = 0.8;


function sendPoseToGodot(pose) {
    if (pose === lastSentPose) return;
    lastSentPose = pose;

    if (gameFrame && gameFrame.contentWindow) {
        gameFrame.contentWindow.postMessage(
            JSON.stringify({
                type: "pose",
                pose: pose
            }),
            "*"
        );
    }

    console.log("Pose sent to Godot:", pose);
}

// Mulai webcam dan model
async function startCamera() {
    try {
        startButton.disabled = true;
        statusText.textContent = "Status: Memuat model...";

        // Load model Teachable Machine
        model = await tmPose.load(
            MODEL_URL + "model.json",
            MODEL_URL + "metadata.json"
        );

        const totalClasses = model.getTotalClasses();

        // Siapkan tampilan confidence sesuai jumlah class
        labelContainer.innerHTML = "";

        for (let i = 0; i < totalClasses; i++) {
            const row = document.createElement("div");
            row.className = "prediction-row";
            row.innerHTML = `
                <div class="prediction-label">
                    <span class="class-name"></span>
                    <span class="confidence"></span>
                </div>
                <div class="bar-background">
                    <div class="bar-fill"></div>
                </div>
            `;
            labelContainer.appendChild(row);
        }

        // Setup webcam
        webcam = new tmPose.Webcam(400, 400, true);
        await webcam.setup();
        await webcam.play();

        ctx = canvas.getContext("2d");

        running = true;
        startButton.disabled = true;
        stopButton.disabled = false;

        statusText.textContent = "Status: Kamera aktif";

        // Mulai membaca pose terus-menerus
        loop();

    } catch (error) {
        console.error(error);
        statusText.textContent =
            "Gagal memulai: " + error.message;

        startButton.disabled = false;
    }
}

// Loop pembacaan webcam
async function loop() {
    if (!running) return;

    webcam.update();

    await predictPose();

    if (running) {
        animationId = requestAnimationFrame(loop);
    }
}

// Prediksi pose
async function predictPose() {
    // Tahap 1: deteksi posisi tubuh
    const { pose, posenetOutput } =
        await model.estimatePose(webcam.canvas);

    // Tahap 2: klasifikasi pose
    const prediction = await model.predict(posenetOutput);

    let highestPrediction = prediction[0];

    prediction.forEach((item, index) => {
        if (item.probability > highestPrediction.probability) {
            highestPrediction = item;
        }

        const row = labelContainer.children[index];

        row.querySelector(".class-name").textContent =
            item.className;

        const percentage = item.probability * 100;

        row.querySelector(".confidence").textContent =
            percentage.toFixed(1) + "%";

        row.querySelector(".bar-fill").style.width =
            percentage + "%";
    });

    currentPose.textContent =
        highestPrediction.className;

    // =========================
    // KIRIM POSE KE GODOT
    // =========================

    const detectedPose = highestPrediction.className
        .toLowerCase()
        .replace(/_/g, " ")
        .trim();

    if (highestPrediction.probability >= CONFIDENCE_THRESHOLD) {
        if (
            detectedPose === "move" ||
            detectedPose === "stop" ||
            detectedPose === "final stop"
        ) {
            sendPoseToGodot(detectedPose);
        } else {
            sendPoseToGodot("none");
        }
    } else {
        sendPoseToGodot("none");
    }

    // =========================
    // GAMBAR WEBCAM & SKELETON
    // =========================

    ctx.drawImage(webcam.canvas, 0, 0);

    if (pose) {
        tmPose.drawKeypoints(pose.keypoints, 0.5, ctx);
        tmPose.drawSkeleton(pose.keypoints, 0.5, ctx);
    }
}

// Hentikan webcam
function stopCamera() {
    running = false;

    if (animationId !== null) {
        cancelAnimationFrame(animationId);
        animationId = null;
    }

    if (webcam) {
        webcam.stop();
        webcam = null;
    }

    ctx.clearRect(0, 0, canvas.width, canvas.height);

    currentPose.textContent = "Belum mendeteksi pose";
    statusText.textContent = "Status: Kamera berhenti";

    startButton.disabled = false;
    stopButton.disabled = true;
}

startButton.addEventListener("click", startCamera);
stopButton.addEventListener("click", stopCamera);
