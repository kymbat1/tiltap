let adminToken = localStorage.getItem('adminToken') || '';

window.onload = () => {
    if (adminToken) {
        document.getElementById('login-overlay').classList.remove('active');
        document.querySelector('.dashboard-wrapper').style.display = 'flex';
        fetchStats();
        fetchLessons();
        fetchUsers();
    }
};

function login() {
    const pwd = document.getElementById('admin-pwd').value;
    if (!pwd) return;
    
    fetch('/api/admin/stats', {
        headers: { 'X-Admin-Password': pwd }
    }).then(res => {
        if (res.ok) {
            adminToken = pwd;
            localStorage.setItem('adminToken', pwd);
            document.getElementById('login-overlay').classList.remove('active');
            document.querySelector('.dashboard-wrapper').style.display = 'flex';
            fetchStats();
            fetchLessons();
            fetchUsers();
        } else {
            document.getElementById('login-error').innerText = "Неверный пароль!";
        }
    }).catch(err => {
        document.getElementById('login-error').innerText = "Ошибка соединения с сервером";
    });
}

function logout() {
    adminToken = '';
    localStorage.removeItem('adminToken');
    document.querySelector('.dashboard-wrapper').style.display = 'none';
    document.getElementById('login-overlay').classList.add('active');
    document.getElementById('admin-pwd').value = '';
    document.getElementById('login-error').innerText = '';
}

function switchTab(tabId, el) {
    document.querySelectorAll('.tab-pane').forEach(t => t.style.display = 'none');
    document.getElementById(tabId + '-tab').style.display = 'block';
    
    document.querySelectorAll('.nav-item').forEach(li => li.classList.remove('active'));
    el.classList.add('active');
}

async function fetchStats() {
    if (!adminToken) return;
    try {
        const res = await fetch('/api/admin/stats', {
            headers: { 'X-Admin-Password': adminToken }
        });
        if (res.ok) {
            const data = await res.json();
            document.getElementById('stat-users').innerText = data.total_users || 0;
            document.getElementById('stat-completions').innerText = data.total_completions || 0;
            document.getElementById('stat-xp').innerText = data.total_xp || 0;
        } else if (res.status === 401) {
            logout();
        }
    } catch (e) { console.error(e); }
}

async function fetchUsers() {
    if (!adminToken) return;
    try {
        const res = await fetch('/api/admin/users', {
            headers: { 'X-Admin-Password': adminToken }
        });
        if (res.ok) {
            const users = await res.json();
            const tbody = document.getElementById('users-tbody');
            tbody.innerHTML = '';
            users.forEach(u => {
                tbody.innerHTML += `
                    <tr>
                        <td><div class="lesson-icon"><ion-icon name="person"></ion-icon></div></td>
                        <td style="font-weight: 600;">${u.name}</td>
                        <td>${u.email}</td>
                        <td><span class="badge">${u.xp} XP</span></td>
                        <td>🔥 ${u.streak} дн.</td>
                        <td>
                            <button class="btn-danger" onclick="deleteUser('${u.email}')" title="Удалить аккаунт навсегда">
                                <ion-icon name="trash-outline"></ion-icon> Удалить
                            </button>
                        </td>
                    </tr>
                `;
            });
        }
    } catch (e) { console.error(e); }
}

async function deleteUser(email) {
    if(!confirm(`Вы уверены, что хотите навсегда удалить пользователя ${email} и весь его прогресс?`)) return;
    try {
        const res = await fetch(`/api/admin/users/${email}`, {
            method: 'DELETE',
            headers: { 'X-Admin-Password': adminToken }
        });
        if (res.ok) {
            fetchUsers();
            fetchStats();
        } else {
            alert('Не удалось удалить пользователя.');
        }
    } catch(e) { console.error(e); }
}


async function fetchLessons() {
    if (!adminToken) return;
    try {
        const res = await fetch('/api/admin/lessons', {
            headers: { 'X-Admin-Password': adminToken }
        });
        if (res.ok) {
            const lessons = await res.json();
            const tbody = document.getElementById('lessons-tbody');
            tbody.innerHTML = '';
            lessons.forEach(l => {
                const iconName = l.icon_name || 'book-outline';
                tbody.innerHTML += `
                    <tr>
                        <td><div class="lesson-icon"><ion-icon name="${iconName}"></ion-icon></div></td>
                        <td style="font-weight: 600;">${l.id}</td>
                        <td>${l.title}</td>
                        <td><span class="badge">${l.level}</span></td>
                        <td>${l.category}</td>
                        <td>
                            <div style="display:flex; gap:8px;">
                                <button class="btn-icon" style="color:var(--accent-blue); padding:8px;" onclick="editLesson('${l.id}')" title="Редактировать">
                                    <ion-icon name="create-outline"></ion-icon>
                                </button>
                                <button class="btn-icon" style="color:var(--danger); padding:8px;" onclick="deleteLesson('${l.id}')" title="Удалить">
                                    <ion-icon name="trash-outline"></ion-icon>
                                </button>
                            </div>
                        </td>
                    </tr>
                `;
            });
        }
    } catch (e) { console.error(e); }
}

function switchModalTab(tabId, event) {
    event.preventDefault();
    document.querySelectorAll('.modal-tab').forEach(t => t.classList.remove('active'));
    document.querySelectorAll('.modal-tab-pane').forEach(t => t.style.display = 'none');
    event.target.classList.add('active');
    document.getElementById('tab-' + tabId).style.display = 'block';
}

let lessonQuestions = [];

function showAddLessonModal() {
    document.getElementById('lesson-form').reset();
    document.getElementById('l-id').readOnly = false;
    document.getElementById('l-mode').value = 'create';
    lessonQuestions = [];
    renderQuestions();
    
    // reset tabs
    document.querySelectorAll('.modal-tab')[0].click();
    document.getElementById('lesson-modal').classList.add('active');
}

async function editLesson(id) {
    document.getElementById('lesson-form').reset();
    document.getElementById('l-id').readOnly = true;
    document.getElementById('l-mode').value = 'edit';
    
    // Fetch lessons and find the current one to pre-fill
    try {
        const res = await fetch('/api/admin/lessons', { headers: { 'X-Admin-Password': adminToken } });
        const lessons = await res.json();
        const lesson = lessons.find(l => l.id === id);
        
        if (lesson) {
            document.getElementById('l-id').value = lesson.id;
            document.getElementById('l-title').value = lesson.title;
            document.getElementById('l-desc').value = lesson.description;
            document.getElementById('l-level').value = lesson.level;
            document.getElementById('l-category').value = lesson.category;
            document.getElementById('l-icon').value = lesson.icon_name;
            document.getElementById('l-position').value = lesson.position;
            
            // Try fetching content (which might not exist, but let's try)
            try {
                const cRes = await fetch(`/api/lessons/${lesson.category}/content`);
                if(cRes.ok) {
                    const cData = await cRes.json();
                    document.getElementById('l-theory').value = cData.theory_html || "";
                    document.getElementById('l-video').value = cData.video_url || "";
                }
            } catch(e) { console.warn("No content found"); }
        }
        
        // Fetch questions
        lessonQuestions = [];
        const qRes = await fetch(`/api/admin/lessons/${id}/questions`, { headers: { 'X-Admin-Password': adminToken } });
        if (qRes.ok) {
            lessonQuestions = await qRes.json();
            // Parse options back to arrays for UI
            lessonQuestions.forEach(q => {
                try { q.parsedOptions = JSON.parse(q.options); } catch(e) { q.parsedOptions = [q.options]; }
                if (!q.type) q.type = 'mcq';
            });
        }
        renderQuestions();
        
        document.querySelectorAll('.modal-tab')[0].click();
        document.getElementById('lesson-modal').classList.add('active');
        
    } catch(err) {
        console.error(err);
        alert('Ошибка при загрузке урока');
    }
}

function renderQuestions() {
    const container = document.getElementById('questions-container');
    container.innerHTML = '';
    lessonQuestions.forEach((q, idx) => {
        const type = q.type || 'mcq';
        
        let html = `
        <div class="q-card">
            <div class="q-card-header">
                <div class="q-card-title">Задание ${idx + 1}</div>
                <div style="display: flex; gap: 10px;">
                    <select onchange="updateQuestion(${idx}, 'type', this.value)" style="padding: 4px 8px; border-radius: 6px;">
                        <option value="mcq" ${type === 'mcq' ? 'selected' : ''}>Тест (MCQ)</option>
                        <option value="voice" ${type === 'voice' ? 'selected' : ''}>Голосовое (Voice)</option>
                        <option value="explanation" ${type === 'explanation' ? 'selected' : ''}>Пояснение (Text)</option>
                    </select>
                    <button type="button" class="btn-del-q" onclick="removeQuestion(${idx})"><ion-icon name="close-circle"></ion-icon></button>
                </div>
            </div>
            
            <div class="form-group">
                <label>Текст вопроса / Пояснения:</label>
                <input type="text" placeholder="Введите текст..." value="${q.question_text || ''}" onchange="updateQuestion(${idx}, 'question_text', this.value)" required>
            </div>
        `;
        
        if (type === 'mcq') {
            const opts = q.parsedOptions || ["", "", "", ""];
            while(opts.length < 4) opts.push("");
            const correctAns = q.correct_answer || opts[0];
            
            html += `
            <div class="q-options" style="margin-top: 12px;">
                <label style="font-size: 13px; color: var(--text-gray);">Варианты ответа (отметьте правильный):</label>
                ${opts.map((opt, oIdx) => `
                    <div class="q-option-row">
                        <input type="radio" name="q_correct_${idx}" value="${opt.replace(/"/g, '&quot;')}" ${correctAns === opt ? 'checked' : ''} onchange="updateQuestion(${idx}, 'correct_answer', this.value)">
                        <input type="text" placeholder="Вариант ${oIdx+1}" value="${opt.replace(/"/g, '&quot;')}" onchange="updateOption(${idx}, ${oIdx}, this.value)" required>
                    </div>
                `).join('')}
            </div>
            `;
        } else if (type === 'voice') {
            html += `
            <div class="form-group" style="margin-top: 12px;">
                <label style="font-size: 13px; color: var(--text-gray);">Ожидаемый текст (то, что должен сказать ученик):</label>
                <input type="text" placeholder="напр. Сәлеметсіз бе" value="${q.expected_text || ''}" onchange="updateQuestion(${idx}, 'expected_text', this.value)" required>
            </div>
            `;
        }
        
        html += `</div>`;
        container.innerHTML += html;
    });
}

function addQuestion() {
    lessonQuestions.push({
        type: "mcq",
        question_text: "",
        parsedOptions: ["", "", "", ""],
        correct_answer: "",
        expected_text: ""
    });
    renderQuestions();
}

function removeQuestion(idx) {
    lessonQuestions.splice(idx, 1);
    renderQuestions();
}

function updateQuestion(idx, field, val) {
    lessonQuestions[idx][field] = val;
    if (field === 'type') {
        renderQuestions();
    }
}

function updateOption(qIdx, oIdx, val) {
    lessonQuestions[qIdx].parsedOptions[oIdx] = val;
    // If they change the text of the selected correct option, update it
    // It's safer if they just click the radio again, but this helps.
}

function closeModal() {
    document.getElementById('lesson-modal').classList.remove('active');
}

async function submitLesson(e) {
    e.preventDefault();
    
    // Validations
    if (lessonQuestions.length !== 7) {
        alert('В уроке должно быть ровно 7 вопросов/заданий!');
        return;
    }
    const types = new Set(lessonQuestions.map(q => q.type || 'mcq'));
    if (types.size < 2) {
        alert('Задания должны быть как минимум двух разных типов (например, Тест и Голосовое).');
        return;
    }

    const mode = document.getElementById('l-mode').value;
    const lId = document.getElementById('l-id').value;
    
    const payload = {
        id: lId,
        title: document.getElementById('l-title').value,
        description: document.getElementById('l-desc').value,
        level: document.getElementById('l-level').value,
        category: document.getElementById('l-category').value,
        icon_name: document.getElementById('l-icon').value || 'book-outline',
        position: parseInt(document.getElementById('l-position').value),
        theory_html: document.getElementById('l-theory').value || "",
        video_url: document.getElementById('l-video').value || ""
    };

    try {
        const params = new URLSearchParams(payload);
        let res;
        if (mode === 'create') {
            res = await fetch(`/api/admin/lessons?${params.toString()}`, {
                method: 'POST',
                headers: { 'X-Admin-Password': adminToken }
            });
        } else {
            res = await fetch(`/api/admin/lessons/${lId}?${params.toString()}`, {
                method: 'PUT',
                headers: { 'X-Admin-Password': adminToken }
            });
        }
        
        if (res.ok) {
            // Save questions
            const formattedQuestions = lessonQuestions.map((q, idx) => {
                let optionsStr = null;
                let correctAns = null;
                let expectedText = null;
                
                const type = q.type || 'mcq';
                if (type === 'mcq') {
                    optionsStr = JSON.stringify(q.parsedOptions);
                    correctAns = q.correct_answer || q.parsedOptions[0];
                } else if (type === 'voice') {
                    expectedText = q.expected_text;
                }
                
                return {
                    id: q.id,
                    step_number: idx,
                    type: type,
                    question_text: q.question_text,
                    options: optionsStr,
                    correct_answer: correctAns,
                    expected_text: expectedText,
                    audio_prompt_url: q.audio_prompt_url || null
                };
            });
            
            await fetch(`/api/admin/lessons/${lId}/questions`, {
                method: 'POST',
                headers: { 'X-Admin-Password': adminToken, 'Content-Type': 'application/json' },
                body: JSON.stringify({ questions: formattedQuestions })
            });
            
            closeModal();
            fetchLessons();
        } else {
            alert('Не удалось сохранить урок.');
        }
    } catch(err) {
        console.error(err);
        alert('Ошибка сервера при сохранении.');
    }
}

async function deleteLesson(id) {
    if(!confirm(`Вы уверены, что хотите удалить урок ${id}?`)) return;
    try {
        const res = await fetch(`/api/admin/lessons/${id}`, {
            method: 'DELETE',
            headers: { 'X-Admin-Password': adminToken }
        });
        if (res.ok) {
            fetchLessons();
        } else {
            alert('Не удалось удалить урок.');
        }
    } catch(e) { console.error(e); }
}
