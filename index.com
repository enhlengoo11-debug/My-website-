<!DOCTYPE html>
<html lang="mn">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Эрүүл Амьдралын Хөтөч</title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/animate.css/4.1.1/animate.min.css"/>
    <style>
        :root {
            --bg: #f0fdf4;
            --card: #ffffff;
            --primary: #22c55e;
            --secondary: #16a34a;
            --accent: #facc15;
            --text: #1f2937;
        }

        body {
            font-family: 'Montserrat', sans-serif;
            background-color: var(--bg);
            color: var(--text);
            margin: 0;
            display: flex;
            align-items: center;
            justify-content: center;
            min-height: 100vh;
        }

        .container {
            width: 90%;
            max-width: 500px;
            background: var(--card);
            border-radius: 24px;
            overflow: hidden;
            box-shadow: 0 20px 50px rgba(0,0,0,0.1);
            position: relative;
        }

        /* Progress Bar */
        .progress-bar {
            height: 6px;
            background: #e5e7eb;
            width: 100%;
        }
        .progress-fill {
            height: 100%;
            background: var(--primary);
            width: 0%;
            transition: width 0.5s ease;
        }

        .media-box {
            width: 100%;
            height: 250px;
            background: #ddd;
            position: relative;
        }

        .media-box img, .media-box video {
            width: 100%;
            height: 100%;
            object-fit: cover;
        }

        .content {
            padding: 30px;
            text-align: center;
        }

        .question-text {
            font-size: 1.4rem;
            font-weight: 700;
            margin-bottom: 25px;
            line-height: 1.4;
        }

        .options-list {
            display: flex;
            flex-direction: column;
            gap: 12px;
        }

        .option-btn {
            padding: 15px;
            border: 2px solid #f3f4f6;
            background: white;
            border-radius: 12px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.2s;
            text-align: left;
        }

        .option-btn:hover {
            border-color: var(--primary);
            background: #f0fdf4;
            transform: translateY(-2px);
        }

        .option-btn:active { transform: scale(0.98); }

        /* Result Section */
        #result-screen { display: none; padding: 40px 20px; text-align: center; }
        .score-circle {
            width: 120px;
            height: 120px;
            border-radius: 50%;
            background: var(--primary);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 2rem;
            margin: 0 auto 20px;
            font-weight: 800;
        }

        .restart-btn {
            margin-top: 20px;
            background: var(--text);
            color: white;
            padding: 12px 30px;
            border-radius: 10px;
            border: none;
            cursor: pointer;
        }
    </style>
</head>
<body>

<div class="container animate__animated animate__fadeIn">
    <div id="quiz-screen">
        <div class="progress-bar"><div class="progress-fill" id="progress"></div></div>
        <div class="media-box" id="media-content">
            </div>
        <div class="content">
            <div class="question-text" id="question">Асуулт ачаалж байна...</div>
            <div class="options-list" id="options">
                </div>
        </div>
    </div>

    <div id="result-screen">
        <div class="score-circle" id="final-score">0</div>
        <h2 id="result-title"></h2>
        <p id="result-desc"></p>
        <button class="restart-btn" onclick="location.reload()">Дахин эхлэх</button>
    </div>
</div>

<script>
    const quizData = [
        {
            q: "Өдөрт хамгийн багадаа хэдэн литр ус уудаг вэ?",
            m: "https://assets.mixkit.co/videos/preview/mixkit-pouring-water-into-a-glass-8406-large.mp4", // Видео жишээ
            type: "video",
            a: [
                { text: "1 литрээс бага", score: 1 },
                { text: "1-2 литр", score: 3 },
                { text: "2 литрээс дээш", score: 5 }
            ]
        },
        {
            q: "Жимс, хүнсний ногоог өдөр тутмын хоолондоо хэрэглэдэг үү?",
            m: "https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=500",
            type: "image",
            a: [
                { text: "Хааяа нэг", score: 2 },
                { text: "Өдөр бүр", score: 5 },
                { text: "Маш бага", score: 0 }
            ]
        },
        // Асуултыг 20 хүртэл доорх загвараар нэмнэ...
    ];

    // Үлдсэн 18 асуултыг автоматаар нэмэх (Жишээ)
    for(let i=3; i<=20; i++) {
        quizData.push({
            q: `Асуулт ${i}: Та чихэрлэг зүйл болон хийжүүлсэн ундаа хэрэглэдэг үү?`,
            m: `https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=500`,
            type: "image",
            a: [{text: "Тийм", score: 1}, {text: "Үгүй", score: 5}, {text: "Дунд зэрэг", score: 3}]
        });
    }

    let currentStep = 0;
    let totalScore = 0;

    function loadQuestion() {
        const data = quizData[currentStep];
        const progress = (currentStep / quizData.length) * 100;
        document.getElementById("progress").style.width = `${progress}%`;

        // Зураг эсвэл видео солих
        const mediaBox = document.getElementById("media-content");
        if(data.type === "video") {
            mediaBox.innerHTML = `<video src="${data.m}" autoplay muted loop></video>`;
        } else {
            mediaBox.innerHTML = `<img src="${data.m}" class="animate__animated animate__fadeIn">`;
        }

        document.getElementById("question").innerText = data.q;
        const optionsBox = document.getElementById("options");
        optionsBox.innerHTML = "";
        
        data.a.forEach(ans => {
            const btn = document.createElement("button");
            btn.className = "option-btn";
            btn.innerText = ans.text;
            btn.onclick = () => handleAnswer(ans.score);
            optionsBox.appendChild(btn);
        });
    }

    function handleAnswer(pts) {
        totalScore += pts;
        currentStep++;
        if(currentStep < quizData.length) {
            loadQuestion();
        } else {
            showResult();
        }
    }

    function showResult() {
        document.getElementById("quiz-screen").style.display = "none";
        const rs = document.getElementById("result-screen");
        rs.style.display = "block";
        rs.className = "animate__animated animate__zoomIn";
        
        document.getElementById("final-score").innerText = totalScore;
        
        let title = "";
        let desc = "";
        if(totalScore >= 80) {
            title = "Эрүүл мэндийн мастер!";
            desc = "Таны хооллолтын дадал маш сайн байна. Ингэж үргэлжлүүлээрэй.";
        } else if(totalScore >= 50) {
            title = "Сайн байна!";
            desc = "Танд сайжруулах зүйл байгаа ч ерөнхийдөө зөв замдаа байна.";
        } else {
            title = "Анхаар!";
            desc = "Хооллолтондоо яаралтай өөрчлөлт оруулахыг зөвлөж байна.";
        }
        
        document.getElementById("result-title").innerText = title;
        document.getElementById("result-desc").innerText = desc;
    }

    loadQuestion();
</script>

</body>
</html>
