<template>
  <div class="game-board">
    <!-- Header -->
    <div class="game-header">
      <h1><i class="fas fa-brain"></i> Mastermind</h1>
      <p class="subtitle">Crack the code with logic and strategy</p>
    </div>

    <!-- Top Controls -->
    <div class="top-controls">
      <div class="game-stats">
        <div class="stat-item">
          <i class="fas fa-clock"></i>
          <span>{{ formatTime(elapsedTime) }}</span>
        </div>
        <div class="stat-item">
          <i class="fas fa-list-ol"></i>
          <span>{{ guesses.length }} / {{ maxAttempts }}</span>
        </div>
        <div class="stat-item">
          <i class="fas fa-star"></i>
          <span>{{ score }}</span>
        </div>
        <button type="button" class="btn-icon" @click="toggleSettings" title="Settings">
          <i class="fas fa-cog"></i>
        </button>
        <button type="button" class="btn-icon" @click="toggleHelp" title="Help">
          <i class="fas fa-question-circle"></i>
        </button>
      </div>
      
      <div class="controls">
        <button type="button" class="btn-primary" @click="startGame">
          <i class="fas fa-sync-alt"></i> New Game
        </button>
        <button type="button" class="btn-secondary" @click="revealAnswer">
          <i :class="showAnswer ? 'fas fa-eye-slash' : 'fas fa-eye'"></i>
          {{ showAnswer ? 'Hide' : 'Reveal' }}
        </button>
      </div>
    </div>

    <!-- Settings Panel -->
    <transition name="slide-down">
      <div v-if="showSettings" class="settings-panel">
        <h3><i class="fas fa-sliders-h"></i> Game Settings</h3>
        <div class="settings-content">
          <div class="setting-group">
            <label><i class="fas fa-layer-group"></i> Difficulty</label>
            <div class="difficulty-options">
              <button 
                v-for="diff in difficulties" 
                :key="diff.name"
                :class="['difficulty-btn', { active: difficulty === diff.name }]"
                @click="setDifficulty(diff.name)"
              >
                <i :class="diff.icon"></i>
                <span>{{ diff.name }}</span>
                <small>{{ diff.desc }}</small>
              </button>
            </div>
          </div>
          <div class="setting-group">
            <label><i class="fas fa-volume-up"></i> Sound Effects</label>
            <button class="toggle-btn" :class="{ active: soundEnabled }" @click="soundEnabled = !soundEnabled">
              <i :class="soundEnabled ? 'fas fa-check' : 'fas fa-times'"></i>
              {{ soundEnabled ? 'On' : 'Off' }}
            </button>
          </div>
        </div>
      </div>
    </transition>

    <!-- Help Panel -->
    <transition name="slide-down">
      <div v-if="showHelp" class="help-panel">
        <h3><i class="fas fa-book"></i> How to Play</h3>
        <div class="help-content">
          <div class="help-section">
            <h4><i class="fas fa-bullseye"></i> Objective</h4>
            <p>Guess the secret color code in {{ maxAttempts }} attempts or less!</p>
          </div>
          <div class="help-section">
            <h4><i class="fas fa-gamepad"></i> How to Play</h4>
            <ol>
              <li>Select or drag colors to make your guess</li>
              <li>Click "Submit" to check your guess</li>
              <li>Use the feedback to refine your next guess</li>
            </ol>
          </div>
          <div class="help-section">
            <h4><i class="fas fa-comment-dots"></i> Feedback</h4>
            <ul class="feedback-legend">
              <li><span class="peg-black"></span> Correct color in correct position</li>
              <li><span class="peg-white"></span> Correct color in wrong position</li>
              <li><span class="peg-empty"></span> Wrong color</li>
            </ul>
          </div>
          <div class="help-section author-info">
            <p><i class="fas fa-user"></i> Author: horace.cui@gmail.com</p>
          </div>
        </div>
      </div>
    </transition>

    <!-- Status Message -->
    <transition name="fade">
      <div class="status" v-if="message" :class="statusClass">
        <i :class="statusIcon"></i>
        {{ message }}
      </div>
    </transition>

    <div class="main-container">
      <!-- Left Panel: History -->
      <div class="left-panel" ref="leftPanel">
        <h3><i class="fas fa-history"></i> Guess History</h3>
        <div class="guess-list">
          <transition-group name="list">
            <div v-if="guesses.length === 0" key="empty" class="empty-history">
              <i class="fas fa-inbox"></i>
              <p>No guesses yet</p>
            </div>
            <div v-for="(guess, index) in guesses" :key="'guess-' + index" class="guess-row">
              <div class="row-number">{{ index + 1 }}</div>
              <div class="pegs">
                <div v-for="(color, i) in guess" :key="i" :style="{ backgroundColor: color }" class="color-peg"></div>
              </div>
              <div class="feedback">
                <span v-for="i in codeLength" :key="i" :class="'feedback-peg feedback-' + feedbacks[index][i-1]"></span>
              </div>
            </div>
          </transition-group>
        </div>
      </div>

      <!-- Center Panel: Current Guess -->
      <div class="center-panel">
        <h3><i class="fas fa-crosshairs"></i> Your Guess</h3>
        <div 
          class="current-guess" 
          :class="{ 'drag-over': dragOverActive }"
          @drop="handleDrop" 
          @dragover="handleDragOver" 
          @dragleave="handleDragLeave"
        >
          <transition-group name="peg">
            <div
              v-for="(color, index) in currentGuess"
              :key="'guess-' + index + '-' + color"
              :style="{ backgroundColor: color }"
              class="color-peg guess-peg"
              @click="removeColor(index)"
              :title="'Click to remove ' + color"
            >
              <span class="remove-icon"><i class="fas fa-times"></i></span>
            </div>
            <div 
              v-for="n in (codeLength - currentGuess.length)" 
              :key="'empty-' + n" 
              class="empty-peg"
            >
              <i class="fas fa-plus"></i>
            </div>
          </transition-group>
        </div>

        <div class="actions">
          <button 
            type="button" 
            class="btn-clear"
            :disabled="currentGuess.length === 0 || gameOver"
            @click="clearGuess"
          >
            <i class="fas fa-eraser"></i> Clear
          </button>
          <button 
            type="button" 
            class="btn-submit"
            :disabled="currentGuess.length !== codeLength || gameOver" 
            @click="submitGuess"
          >
            <i class="fas fa-paper-plane"></i> Submit
          </button>
        </div>
      </div>

      <!-- Right Panel: Color Palette -->
      <div class="right-panel">
        <h3><i class="fas fa-palette"></i> Color Palette</h3>
        <div class="color-picker">
          <div
            v-for="(color, index) in colors"
            :key="color.value"
            :style="{ backgroundColor: color.value }"
            class="color-option"
            :class="{ 
              selected: currentGuess.includes(color.value),
              disabled: gameOver 
            }"
            :draggable="!gameOver"
            @click="selectColor(color.value)"
            @dragstart="handleDragStart($event, color.value)"
            @dragend="handleDragEnd"
            :title="color.name"
          >
            <span class="color-name">{{ color.name }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Answer Reveal -->
    <transition name="fade">
      <div v-if="showAnswer" class="answer">
        <h3><i class="fas fa-unlock"></i> Secret Code</h3>
        <div class="answer-row">
          <div v-for="(color, index) in secretCode" :key="index" :style="{ backgroundColor: color }" class="color-peg answer-peg">
            <div class="peg-shine"></div>
          </div>
        </div>
      </div>
    </transition>

    <!-- Game Over Modal -->
    <transition name="modal">
      <div v-if="showGameOverModal" class="modal-overlay" @click="closeModal">
        <div class="modal-content" @click.stop>
          <div class="modal-header" :class="isWin ? 'win' : 'lose'">
            <i :class="isWin ? 'fas fa-trophy' : 'fas fa-face-sad-tear'"></i>
            <h2>{{ isWin ? 'Congratulations!' : 'Game Over' }}</h2>
          </div>
          <div class="modal-body">
            <div class="final-stats">
              <div class="stat">
                <i class="fas fa-clock"></i>
                <span class="label">Time</span>
                <span class="value">{{ formatTime(elapsedTime) }}</span>
              </div>
              <div class="stat">
                <i class="fas fa-list-ol"></i>
                <span class="label">Attempts</span>
                <span class="value">{{ guesses.length }}</span>
              </div>
              <div class="stat">
                <i class="fas fa-star"></i>
                <span class="label">Score</span>
                <span class="value">{{ score }}</span>
              </div>
            </div>
            <div class="secret-reveal">
              <p>The secret code was:</p>
              <div class="answer-row">
                <div v-for="(color, index) in secretCode" :key="index" :style="{ backgroundColor: color }" class="color-peg"></div>
              </div>
            </div>
          </div>
          <div class="modal-footer">
            <button class="btn-primary" @click="startGame">
              <i class="fas fa-redo"></i> Play Again
            </button>
            <button class="btn-secondary" @click="closeModal">
              <i class="fas fa-times"></i> Close
            </button>
          </div>
        </div>
      </div>
    </transition>
  </div>
</template>

<script>
const DIFFICULTIES = {
  Easy: { codeLength: 4, maxAttempts: 12, colors: 6, timeBonus: 1 },
  Medium: { codeLength: 5, maxAttempts: 10, colors: 8, timeBonus: 1.5 },
  Hard: { codeLength: 6, maxAttempts: 8, colors: 10, timeBonus: 2 }
};

const COLOR_PALETTE = [
  { name: 'Crimson', value: '#DC143C' },
  { name: 'Royal Blue', value: '#4169E1' },
  { name: 'Emerald', value: '#50C878' },
  { name: 'Gold', value: '#FFD700' },
  { name: 'Tangerine', value: '#FF8C00' },
  { name: 'Violet', value: '#8B00FF' },
  { name: 'Hot Pink', value: '#FF69B4' },
  { name: 'Turquoise', value: '#40E0D0' },
  { name: 'Coral', value: '#FF7F50' },
  { name: 'Lime', value: '#32CD32' }
];

export default {
  name: 'GameBoard',
  data() {
    return {
      difficulty: 'Easy',
      difficulties: [
        { name: 'Easy', icon: 'fas fa-smile', desc: '4 pegs, 6 colors' },
        { name: 'Medium', icon: 'fas fa-meh', desc: '5 pegs, 8 colors' },
        { name: 'Hard', icon: 'fas fa-grimace', desc: '6 pegs, 10 colors' }
      ],
      colors: [],
      secretCode: [],
      guesses: [],
      feedbacks: [],
      currentGuess: [],
      showAnswer: false,
      showSettings: false,
      showHelp: false,
      showGameOverModal: false,
      message: '',
      gameOver: false,
      isWin: false,
      codeLength: 4,
      maxAttempts: 12,
      draggedColor: null,
      dragOverActive: false,
      soundEnabled: true,
      elapsedTime: 0,
      timerInterval: null,
      score: 0,
    };
  },
  computed: {
    statusClass() {
      if (this.isWin) return 'status-win';
      if (this.gameOver && !this.isWin) return 'status-lose';
      return 'status-info';
    },
    statusIcon() {
      if (this.isWin) return 'fas fa-trophy';
      if (this.gameOver && !this.isWin) return 'fas fa-face-sad-tear';
      return 'fas fa-info-circle';
    }
  },
  methods: {
    startGame() {
      const config = DIFFICULTIES[this.difficulty];
      this.codeLength = config.codeLength;
      this.maxAttempts = config.maxAttempts;
      this.colors = COLOR_PALETTE.slice(0, config.colors);
      
      this.secretCode = Array.from(
        { length: this.codeLength }, 
        () => this.colors[Math.floor(Math.random() * this.colors.length)].value
      );
      
      this.guesses = [];
      this.feedbacks = [];
      this.currentGuess = [];
      this.showAnswer = false;
      this.showGameOverModal = false;
      this.message = '';
      this.gameOver = false;
      this.isWin = false;
      this.draggedColor = null;
      this.elapsedTime = 0;
      this.score = 0;
      
      this.startTimer();
      this.playSound('start');
    },
    
    setDifficulty(diff) {
      if (this.guesses.length === 0 || confirm('Starting a new game will reset your progress. Continue?')) {
        this.difficulty = diff;
        this.startGame();
      }
    },
    
    toggleSettings() {
      this.showSettings = !this.showSettings;
      if (this.showSettings) this.showHelp = false;
    },
    
    toggleHelp() {
      this.showHelp = !this.showHelp;
      if (this.showHelp) this.showSettings = false;
    },
    
    selectColor(color) {
      if (this.gameOver) return;
      if (this.currentGuess.length < this.codeLength) {
        this.currentGuess.push(color);
        this.playSound('select');
      }
    },
    
    removeColor(index) {
      if (this.gameOver) return;
      this.currentGuess.splice(index, 1);
      this.playSound('remove');
    },
    
    clearGuess() {
      this.currentGuess = [];
      this.playSound('remove');
    },
    
    submitGuess() {
      if (this.currentGuess.length !== this.codeLength) {
        this.message = `Please select ${this.codeLength} colors before submitting!`;
        this.playSound('error');
        return;
      }

      this.guesses.push([...this.currentGuess]);
      const fb = this.evaluateGuess(this.currentGuess);
      this.feedbacks.push(fb);

      const blacks = fb.filter(p => p === 'black').length;
      
      if (blacks === this.codeLength) {
        this.isWin = true;
        this.gameOver = true;
        this.calculateScore();
        this.message = '🎉 Brilliant! You cracked the code!';
        this.playSound('win');
        this.stopTimer();
        setTimeout(() => this.showGameOverModal = true, 1000);
      } else if (this.guesses.length >= this.maxAttempts) {
        this.isWin = false;
        this.gameOver = true;
        this.message = '💔 Out of attempts! Better luck next time!';
        this.playSound('lose');
        this.stopTimer();
        setTimeout(() => this.showGameOverModal = true, 1000);
      } else {
        this.message = '';
        this.playSound('submit');
      }

      this.currentGuess = [];
      
      // 自动滚动到底部显示最新的 guess
      this.$nextTick(() => {
        const leftPanel = this.$refs.leftPanel;
        if (leftPanel) {
          leftPanel.scrollTop = leftPanel.scrollHeight;
        }
      });
    },
    
    evaluateGuess(guess) {
      const feedback = [];
      const secretCopy = [...this.secretCode];
      const guessCopy = [...guess];

      // Exact matches
      for (let i = 0; i < this.codeLength; i++) {
        if (guessCopy[i] === secretCopy[i]) {
          feedback.push('black');
          secretCopy[i] = null;
          guessCopy[i] = null;
        }
      }

      // Color-only matches
      for (let i = 0; i < this.codeLength; i++) {
        if (guessCopy[i] != null) {
          const idx = secretCopy.indexOf(guessCopy[i]);
          if (idx !== -1) {
            feedback.push('white');
            secretCopy[idx] = null;
            guessCopy[i] = null;
          }
        }
      }

      while (feedback.length < this.codeLength) feedback.push('empty');

      feedback.sort((a, b) => {
        const order = { black: 0, white: 1, empty: 2 };
        return order[a] - order[b];
      });

      return feedback;
    },
    
    calculateScore() {
      const config = DIFFICULTIES[this.difficulty];
      const baseScore = 1000;
      const attemptPenalty = (this.guesses.length - 1) * 50;
      const timeBonus = Math.max(0, (300 - this.elapsedTime) * config.timeBonus);
      this.score = Math.max(0, Math.round(baseScore - attemptPenalty + timeBonus));
    },
    
    revealAnswer() {
      this.showAnswer = !this.showAnswer;
      this.playSound('click');
    },
    
    closeModal() {
      this.showGameOverModal = false;
    },
    
    startTimer() {
      this.stopTimer();
      this.timerInterval = setInterval(() => {
        if (!this.gameOver) {
          this.elapsedTime++;
        }
      }, 1000);
    },
    
    stopTimer() {
      if (this.timerInterval) {
        clearInterval(this.timerInterval);
        this.timerInterval = null;
      }
    },
    
    formatTime(seconds) {
      const mins = Math.floor(seconds / 60);
      const secs = seconds % 60;
      return `${mins}:${secs.toString().padStart(2, '0')}`;
    },
    
    playSound(type) {
      if (!this.soundEnabled) return;
      
      // Web Audio API for simple sounds
      const audioContext = new (window.AudioContext || window.webkitAudioContext)();
      const oscillator = audioContext.createOscillator();
      const gainNode = audioContext.createGain();
      
      oscillator.connect(gainNode);
      gainNode.connect(audioContext.destination);
      
      const sounds = {
        select: { freq: 600, duration: 0.1 },
        remove: { freq: 400, duration: 0.1 },
        submit: { freq: 800, duration: 0.15 },
        win: { freq: 1000, duration: 0.3 },
        lose: { freq: 300, duration: 0.4 },
        start: { freq: 700, duration: 0.2 },
        error: { freq: 200, duration: 0.15 },
        click: { freq: 500, duration: 0.05 }
      };
      
      const sound = sounds[type] || sounds.click;
      
      oscillator.frequency.value = sound.freq;
      oscillator.type = 'sine';
      gainNode.gain.setValueAtTime(0.1, audioContext.currentTime);
      gainNode.gain.exponentialRampToValueAtTime(0.01, audioContext.currentTime + sound.duration);
      
      oscillator.start(audioContext.currentTime);
      oscillator.stop(audioContext.currentTime + sound.duration);
    },
    
    handleDragStart(event, color) {
      this.draggedColor = color;
      event.dataTransfer.effectAllowed = 'copy';
    },
    
    handleDragEnd() {
      this.draggedColor = null;
      this.dragOverActive = false;
    },
    
    handleDragOver(event) {
      event.preventDefault();
      event.dataTransfer.dropEffect = 'copy';
      this.dragOverActive = true;
    },
    
    handleDragLeave() {
      this.dragOverActive = false;
    },
    
    handleDrop(event) {
      event.preventDefault();
      this.dragOverActive = false;
      if (this.draggedColor && this.currentGuess.length < this.codeLength) {
        this.currentGuess.push(this.draggedColor);
        this.playSound('select');
      }
    },
  },
  mounted() {
    this.startGame();
  },
  beforeUnmount() {
    this.stopTimer();
  }
};
</script>

<style scoped>
* {
  box-sizing: border-box;
}

/* Main Container */
.game-board {
  display: flex;
  flex-direction: column;
  align-items: center;
  min-height: 100vh;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  padding: 10px 20px 20px;
  font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
  color: #2c3e50;
}

/* Header */
.game-header {
  text-align: center;
  margin-bottom: 15px;
}

.game-header h1 {
  font-family: 'Poppins', sans-serif;
  color: white;
  text-shadow: 3px 3px 6px rgba(0, 0, 0, 0.3);
  margin: 0 0 5px 0;
  font-size: 3em;
  font-weight: 700;
  letter-spacing: 1px;
}

.game-header h1 i {
  margin-right: 10px;
  animation: pulse 2s ease-in-out infinite;
}

@keyframes pulse {
  0%, 100% { transform: scale(1); }
  50% { transform: scale(1.1); }
}

.subtitle {
  color: rgba(255, 255, 255, 0.9);
  font-size: 1.1em;
  margin: 0;
  font-weight: 400;
}

/* Top Controls */
.top-controls {
  display: flex;
  justify-content: space-between;
  align-items: center;
  width: 100%;
  max-width: 1200px;
  margin-bottom: 20px;
  gap: 20px;
  flex-wrap: wrap;
}

.game-stats {
  display: flex;
  gap: 15px;
  background: rgba(255, 255, 255, 0.95);
  padding: 12px 20px;
  border-radius: 50px;
  box-shadow: 0 4px 15px rgba(0, 0, 0, 0.2);
}

.stat-item {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 600;
  color: #667eea;
  font-size: 1em;
}

.stat-item i {
  font-size: 1.2em;
}

.controls {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
}

/* Buttons */
.btn-primary,
.btn-secondary,
.btn-icon,
.btn-submit,
.btn-clear {
  padding: 10px 20px;
  border: none;
  border-radius: 10px;
  font-size: 1em;
  cursor: pointer;
  font-weight: 600;
  transition: all 0.3s ease;
  font-family: 'Inter', sans-serif;
  display: inline-flex;
  align-items: center;
  gap: 8px;
  box-shadow: 0 4px 10px rgba(0, 0, 0, 0.15);
}

.btn-icon {
  padding: 10px 12px;
  background-color: rgba(255, 255, 255, 0.9);
  color: #667eea;
}

.btn-icon:hover {
  background-color: white;
  transform: translateY(-2px);
  box-shadow: 0 6px 15px rgba(0, 0, 0, 0.2);
}

.btn-primary {
  background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
  color: white;
}

.btn-primary:hover:not(:disabled) {
  transform: translateY(-2px);
  box-shadow: 0 6px 20px rgba(76, 175, 80, 0.4);
}

.btn-secondary {
  background: linear-gradient(135deg, #2196F3 0%, #0b7dda 100%);
  color: white;
}

.btn-secondary:hover {
  transform: translateY(-2px);
  box-shadow: 0 6px 20px rgba(33, 150, 243, 0.4);
}

.btn-submit {
  background: linear-gradient(135deg, #ff9800 0%, #e68900 100%);
  color: white;
  padding: 14px 35px;
  font-size: 1.1em;
  border-radius: 12px;
}

.btn-submit:hover:not(:disabled) {
  transform: translateY(-3px);
  box-shadow: 0 8px 25px rgba(255, 152, 0, 0.4);
}

.btn-submit:disabled,
.btn-clear:disabled {
  background: #ccc;
  cursor: not-allowed;
  opacity: 0.6;
  transform: none;
}

.btn-clear {
  background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
  color: white;
  padding: 14px 25px;
  font-size: 1.1em;
  border-radius: 12px;
}

.btn-clear:hover:not(:disabled) {
  transform: translateY(-3px);
  box-shadow: 0 8px 25px rgba(244, 67, 54, 0.4);
}

/* Settings Panel */
.settings-panel,
.help-panel {
  width: 100%;
  max-width: 1200px;
  background: white;
  border-radius: 12px;
  padding: 25px;
  margin-bottom: 20px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.15);
}

.settings-panel h3,
.help-panel h3 {
  margin: 0 0 20px 0;
  color: #667eea;
  font-family: 'Poppins', sans-serif;
  font-size: 1.5em;
  display: flex;
  align-items: center;
  gap: 10px;
}

.settings-content {
  display: flex;
  flex-direction: column;
  gap: 25px;
}

.setting-group {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.setting-group label {
  font-weight: 600;
  color: #333;
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 1.1em;
}

.difficulty-options {
  display: flex;
  gap: 15px;
  flex-wrap: wrap;
}

.difficulty-btn {
  flex: 1;
  min-width: 150px;
  padding: 20px;
  border: 3px solid #e0e0e0;
  border-radius: 12px;
  background: white;
  cursor: pointer;
  transition: all 0.3s ease;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  font-family: 'Inter', sans-serif;
}

.difficulty-btn i {
  font-size: 2em;
  color: #667eea;
}

.difficulty-btn span {
  font-weight: 600;
  font-size: 1.1em;
  color: #333;
}

.difficulty-btn small {
  color: #777;
  font-size: 0.85em;
}

.difficulty-btn:hover {
  border-color: #667eea;
  transform: translateY(-2px);
  box-shadow: 0 4px 15px rgba(102, 126, 234, 0.3);
}

.difficulty-btn.active {
  border-color: #667eea;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
}

.difficulty-btn.active i,
.difficulty-btn.active span,
.difficulty-btn.active small {
  color: white;
}

.toggle-btn {
  padding: 12px 25px;
  border: 2px solid #e0e0e0;
  border-radius: 10px;
  background: white;
  cursor: pointer;
  font-weight: 600;
  font-size: 1em;
  transition: all 0.3s ease;
  display: inline-flex;
  align-items: center;
  gap: 8px;
  width: fit-content;
}

.toggle-btn:hover {
  border-color: #667eea;
}

.toggle-btn.active {
  background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
  color: white;
  border-color: #4CAF50;
}

/* Help Panel */
.help-content {
  display: flex;
  flex-direction: column;
  gap: 20px;
}

.help-section {
  padding: 15px;
  background: #f9f9f9;
  border-radius: 8px;
  border-left: 4px solid #667eea;
}

.help-section h4 {
  margin: 0 0 12px 0;
  color: #667eea;
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 1.1em;
}

.help-section p,
.help-section ol,
.help-section ul {
  margin: 0;
  color: #555;
  line-height: 1.6;
}

.help-section ol,
.help-section ul {
  padding-left: 25px;
}

.help-section li {
  margin-bottom: 8px;
}

.feedback-legend {
  list-style: none;
  padding: 0;
}

.feedback-legend li {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 10px;
}

.peg-black,
.peg-white,
.peg-empty {
  width: 20px;
  height: 20px;
  border-radius: 50%;
  border: 2px solid #333;
  flex-shrink: 0;
}

.peg-black {
  background-color: #000;
}

.peg-white {
  background-color: #fff;
}

.peg-empty {
  background-color: transparent;
  border-style: dashed;
  border-color: #999;
}

.author-info {
  text-align: center;
  border-left: none;
  background: transparent;
  padding: 10px 0 0 0;
  margin-top: 10px;
  border-top: 1px solid #e0e0e0;
}

.author-info p {
  color: #868e96;
  font-size: 0.9em;
  margin: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

/* Status */
.status {
  padding: 15px 25px;
  border-radius: 12px;
  margin-bottom: 15px;
  font-weight: 600;
  font-size: 1.1em;
  min-width: 350px;
  text-align: center;
  box-shadow: 0 4px 15px rgba(0, 0, 0, 0.15);
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
}

.status i {
  font-size: 1.3em;
}

.status-info {
  background: linear-gradient(135deg, #fff3cd 0%, #ffeaa7 100%);
  color: #856404;
  border: 2px solid #ffc107;
}

.status-win {
  background: linear-gradient(135deg, #d4edda 0%, #c3e6cb 100%);
  color: #155724;
  border: 2px solid #28a745;
  animation: celebrate 0.6s ease-in-out;
}

.status-lose {
  background: linear-gradient(135deg, #f8d7da 0%, #f5c6cb 100%);
  color: #721c24;
  border: 2px solid #dc3545;
}

@keyframes celebrate {
  0%, 100% { transform: scale(1); }
  25% { transform: scale(1.05) rotate(-2deg); }
  75% { transform: scale(1.05) rotate(2deg); }
}

/* Main Container */
.main-container {
  display: flex;
  gap: 25px;
  background-color: rgba(255, 255, 255, 0.98);
  padding: 30px;
  border-radius: 16px;
  box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
  max-width: 1200px;
  width: 100%;
  backdrop-filter: blur(10px);
}

.left-panel,
.center-panel,
.right-panel {
  flex: 1;
  min-width: 220px;
}

.left-panel h3,
.center-panel h3,
.right-panel h3 {
  color: #667eea;
  margin: 0 0 15px 0;
  font-size: 1.2em;
  font-weight: 600;
  display: flex;
  align-items: center;
  gap: 8px;
  font-family: 'Poppins', sans-serif;
}

/* Guess List */
.left-panel {
  max-height: 550px;
  overflow-y: auto;
}

.guess-list {
  border: 2px solid #e8e8e8;
  padding: 15px;
  border-radius: 12px;
  background: linear-gradient(135deg, #f9f9f9 0%, #ffffff 100%);
  min-height: 250px;
}

/* Custom scrollbar */
.left-panel::-webkit-scrollbar {
  width: 8px;
}

.left-panel::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 10px;
}

.left-panel::-webkit-scrollbar-thumb {
  background: #667eea;
  border-radius: 10px;
}

.left-panel::-webkit-scrollbar-thumb:hover {
  background: #764ba2;
}

.empty-history {
  text-align: center;
  color: #999;
  padding: 40px 20px;
  font-style: italic;
}

.empty-history i {
  font-size: 3em;
  opacity: 0.3;
  display: block;
  margin-bottom: 15px;
}

.guess-row {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 12px;
  padding: 12px;
  background-color: white;
  border-radius: 10px;
  border-left: 4px solid #667eea;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
  transition: all 0.2s ease;
}

.guess-row:hover {
  transform: translateX(5px);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.12);
}

.row-number {
  width: 32px;
  height: 32px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  font-weight: bold;
  font-size: 0.95em;
  border-radius: 50%;
  flex-shrink: 0;
}

.pegs {
  display: flex;
  gap: 8px;
  flex: 1;
}

/* Color Pegs */
.color-peg {
  width: 36px;
  height: 36px;
  border: none;
  border-radius: 50%;
  cursor: pointer;
  transition: all 0.2s ease;
  box-shadow: 0 3px 8px rgba(0, 0, 0, 0.2), inset 0 -2px 5px rgba(0, 0, 0, 0.3);
  position: relative;
  flex-shrink: 0;
}

.color-peg::before {
  content: '';
  position: absolute;
  top: 15%;
  left: 20%;
  width: 40%;
  height: 40%;
  background: radial-gradient(circle, rgba(255, 255, 255, 0.8) 0%, transparent 70%);
  border-radius: 50%;
  pointer-events: none;
}

.guess-peg {
  cursor: pointer;
  position: relative;
}

.guess-peg .remove-icon {
  position: absolute;
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%);
  background: rgba(255, 255, 255, 0.95);
  color: #f44336;
  width: 24px;
  height: 24px;
  border-radius: 50%;
  display: none;
  align-items: center;
  justify-content: center;
  font-size: 0.9em;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.3);
}

.guess-peg:hover .remove-icon {
  display: flex;
}

.guess-peg:hover {
  transform: scale(1.15);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.3);
}

.empty-peg {
  width: 36px;
  height: 36px;
  border: 2px dashed #ccc;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  color: #ccc;
  font-size: 1.2em;
  flex-shrink: 0;
  transition: all 0.2s ease;
}

.empty-peg i {
  opacity: 0.5;
}

/* Feedback */
.feedback {
  display: flex;
  gap: 5px;
  margin-left: auto;
  flex-shrink: 0;
}

.feedback-peg {
  width: 14px;
  height: 14px;
  border-radius: 50%;
  border: 2px solid #333;
  flex-shrink: 0;
}

.feedback-black {
  background-color: #000;
  box-shadow: inset 0 2px 4px rgba(255, 255, 255, 0.2);
}

.feedback-white {
  background-color: #fff;
  box-shadow: inset 0 2px 4px rgba(0, 0, 0, 0.1);
}

.feedback-empty {
  background-color: transparent;
  border: 2px dotted #ddd;
}

/* Current Guess */
.center-panel {
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.current-guess {
  display: flex;
  gap: 12px;
  justify-content: center;
  align-items: center;
  margin: 25px 0;
  padding: 25px;
  border: 3px dashed #667eea;
  border-radius: 16px;
  min-height: 100px;
  background: linear-gradient(135deg, #f0f4ff 0%, #e8ecff 100%);
  transition: all 0.3s ease;
}

.current-guess.drag-over {
  background: linear-gradient(135deg, #e0e8ff 0%, #d0dcff 100%);
  border-color: #764ba2;
  box-shadow: 0 0 20px rgba(102, 126, 234, 0.5);
  transform: scale(1.02);
}

.actions {
  display: flex;
  justify-content: center;
  gap: 15px;
}

/* Color Picker */
.right-panel {
  display: flex;
  flex-direction: column;
  justify-content: flex-start;
}

.right-panel h3 {
  flex-shrink: 0;
}

.color-picker {
  display: flex;
  flex-direction: column;
  gap: 12px;
  background: linear-gradient(135deg, #f9f9f9 0%, #ffffff 100%);
  padding: 18px;
  border-radius: 12px;
  border: 2px solid #e8e8e8;
}

.color-option {
  width: 55px;
  height: 55px;
  border: none;
  border-radius: 50%;
  cursor: pointer;
  transition: all 0.3s ease;
  box-shadow: 0 3px 10px rgba(0, 0, 0, 0.2), inset 0 -2px 5px rgba(0, 0, 0, 0.3);
  position: relative;
  align-self: center;
}

.color-option::before {
  content: '';
  position: absolute;
  top: 15%;
  left: 20%;
  width: 40%;
  height: 40%;
  background: radial-gradient(circle, rgba(255, 255, 255, 0.8) 0%, transparent 70%);
  border-radius: 50%;
  pointer-events: none;
}

.color-option .color-name {
  position: absolute;
  left: 70px;
  top: 50%;
  transform: translateY(-50%);
  background: rgba(0, 0, 0, 0.8);
  color: white;
  padding: 5px 10px;
  border-radius: 6px;
  font-size: 0.85em;
  white-space: nowrap;
  opacity: 0;
  pointer-events: none;
  transition: opacity 0.2s ease;
  z-index: 10;
}

.color-option:hover .color-name {
  opacity: 1;
}

.color-option:hover {
  transform: scale(1.2);
  box-shadow: 0 5px 20px rgba(0, 0, 0, 0.35);
}

.color-option.selected {
  box-shadow: 0 0 0 4px white, 0 0 0 8px #667eea, 0 5px 20px rgba(102, 126, 234, 0.5);
  transform: scale(1.15);
  animation: selectPulse 0.4s ease;
}

@keyframes selectPulse {
  0%, 100% { transform: scale(1.15); }
  50% { transform: scale(1.25); }
}

.color-option.disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.color-option.disabled:hover {
  transform: none;
}

/* Answer Reveal */
.answer {
  margin-top: 25px;
  padding: 25px;
  background: rgba(255, 255, 255, 0.98);
  border-radius: 16px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.2);
  max-width: 600px;
  backdrop-filter: blur(10px);
}

.answer h3 {
  color: #667eea;
  margin: 0 0 20px 0;
  font-size: 1.3em;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
  font-family: 'Poppins', sans-serif;
}

.answer-row {
  display: flex;
  justify-content: center;
  gap: 15px;
  flex-wrap: wrap;
}

.answer-peg {
  width: 50px;
  height: 50px;
  animation: revealPeg 0.5s ease backwards;
}

.answer-peg:nth-child(1) { animation-delay: 0.1s; }
.answer-peg:nth-child(2) { animation-delay: 0.2s; }
.answer-peg:nth-child(3) { animation-delay: 0.3s; }
.answer-peg:nth-child(4) { animation-delay: 0.4s; }
.answer-peg:nth-child(5) { animation-delay: 0.5s; }
.answer-peg:nth-child(6) { animation-delay: 0.6s; }

@keyframes revealPeg {
  from {
    opacity: 0;
    transform: scale(0) rotate(180deg);
  }
  to {
    opacity: 1;
    transform: scale(1) rotate(0deg);
  }
}

.peg-shine {
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  border-radius: 50%;
  background: linear-gradient(135deg, rgba(255,255,255,0.4) 0%, transparent 50%);
}

/* Game Over Modal */
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.7);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
  backdrop-filter: blur(5px);
}

.modal-content {
  background: white;
  border-radius: 20px;
  box-shadow: 0 20px 60px rgba(0, 0, 0, 0.3);
  max-width: 500px;
  width: 90%;
  overflow: hidden;
  animation: modalSlideIn 0.4s ease;
}

@keyframes modalSlideIn {
  from {
    opacity: 0;
    transform: translateY(-50px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

.modal-header {
  padding: 30px;
  text-align: center;
  color: white;
}

.modal-header.win {
  background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
}

.modal-header.lose {
  background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
}

.modal-header i {
  font-size: 4em;
  margin-bottom: 15px;
  display: block;
  animation: iconBounce 0.6s ease;
}

@keyframes iconBounce {
  0%, 100% { transform: translateY(0); }
  50% { transform: translateY(-20px); }
}

.modal-header h2 {
  margin: 0;
  font-size: 2em;
  font-family: 'Poppins', sans-serif;
}

.modal-body {
  padding: 30px;
}

.final-stats {
  display: flex;
  justify-content: space-around;
  margin-bottom: 25px;
}

.stat {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
}

.stat i {
  font-size: 2em;
  color: #667eea;
}

.stat .label {
  font-size: 0.85em;
  color: #777;
  font-weight: 500;
}

.stat .value {
  font-size: 1.5em;
  font-weight: 700;
  color: #333;
}

.secret-reveal {
  text-align: center;
  padding: 20px;
  background: #f9f9f9;
  border-radius: 12px;
}

.secret-reveal p {
  margin: 0 0 15px 0;
  font-weight: 600;
  color: #555;
}

.modal-footer {
  padding: 20px 30px 30px;
  display: flex;
  gap: 15px;
  justify-content: center;
}

.modal-footer button {
  flex: 1;
}

/* Animations */
.fade-enter-active, .fade-leave-active {
  transition: all 0.3s ease;
}

.fade-enter-from, .fade-leave-to {
  opacity: 0;
  transform: translateY(-10px);
}

.slide-down-enter-active, .slide-down-leave-active {
  transition: all 0.3s ease;
}

.slide-down-enter-from, .slide-down-leave-to {
  opacity: 0;
  transform: translateY(-20px);
  max-height: 0;
}

.modal-enter-active, .modal-leave-active {
  transition: opacity 0.3s ease;
}

.modal-enter-from, .modal-leave-to {
  opacity: 0;
}

.list-enter-active, .list-leave-active {
  transition: all 0.3s ease;
}

.list-enter-from {
  opacity: 0;
  transform: translateX(-20px);
}

.list-leave-to {
  opacity: 0;
  transform: translateX(20px);
}

.peg-enter-active {
  transition: all 0.3s ease;
}

.peg-enter-from {
  opacity: 0;
  transform: scale(0);
}

/* Responsive Design */
@media (max-width: 1024px) {
  .main-container {
    flex-direction: column;
    gap: 25px;
    padding: 20px;
  }

  .color-picker {
    flex-direction: row;
    flex-wrap: wrap;
    justify-content: center;
  }

  .left-panel {
    max-height: 350px;
  }

  .top-controls {
    flex-direction: row;
    align-items: center;
    justify-content: space-between;
  }

  .game-stats {
    justify-content: center;
    flex: 1;
    flex-wrap: wrap;
  }

  .controls {
    justify-content: center;
    gap: 8px;
    flex-wrap: nowrap;
  }
  
  /* 在移动端保持 controls 的两个按钮在同一行 */
  .controls .btn-primary,
  .controls .btn-secondary {
    flex: 1;
    min-width: 0;
  }
  
  /* 让图标按钮更紧凑 */
  .btn-icon {
    padding: 8px 10px;
  }
}

@media (max-width: 768px) {
  .game-header h1 {
    font-size: 2em;
  }

  .subtitle {
    font-size: 0.95em;
  }

  .main-container {
    padding: 15px;
  }

  .status {
    min-width: 280px;
    font-size: 1em;
    padding: 12px 20px;
  }

  .difficulty-btn {
    min-width: 120px;
    padding: 15px;
  }

  .color-option {
    width: 50px;
    height: 50px;
  }

  /* 确保简单模式(6个球)在移动端一行显示 */
  .color-picker {
    gap: 10px;
    padding: 15px 10px;
  }

  .current-guess {
    padding: 20px 10px;
    gap: 8px;
  }

  .color-peg {
    width: 32px;
    height: 32px;
  }

  .guess-peg {
    width: 32px;
    height: 32px;
  }

  .empty-peg {
    width: 32px;
    height: 32px;
  }
}

@media (max-width: 480px) {
  .game-board {
    padding: 10px;
  }

  .game-header h1 {
    font-size: 1.8em;
  }

  /* 保持 controls 的两个按钮在同一行 */
  .controls {
    display: flex;
    flex-direction: row;
    gap: 8px;
    width: 100%;
  }

  .controls button {
    flex: 1;
  }

  .difficulty-options {
    flex-direction: column;
  }

  .difficulty-btn {
    width: 100%;
  }

  /* 小屏幕下进一步优化，确保6个球能在一行 */
  .color-option {
    width: 45px;
    height: 45px;
  }

  .color-picker {
    gap: 8px;
    padding: 12px 8px;
  }

  .actions {
    flex-direction: column;
    width: 100%;
  }

  .actions button {
    width: 100%;
  }
}
</style>
