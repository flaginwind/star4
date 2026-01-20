<template>
  <div class="game-board">
    <h1>Mastermind Game</h1>

    <div class="controls">
      <button type="button" class="btn-primary" @click="startGame">🔄 New Game</button>
      <button type="button" class="btn-secondary" @click="revealAnswer">{{ showAnswer ? '👁️ Hide Answer' : '👁️ Show Answer' }}</button>
    </div>

    <div class="status" v-if="message" :class="gameOver && guesses.length > 0 && feedbacks[guesses.length-1][0] !== undefined && feedbacks[guesses.length-1].filter(f => f === 'black').length === codeLength ? 'status-win' : 'status-info'">{{ message }}</div>

    <div class="attempts-counter">Attempts: {{ guesses.length }} / {{ maxAttempts }}</div>

    <div class="main-container">
      <div class="left-panel">
        <h3>History</h3>
        <div class="guess-list">
          <div v-if="guesses.length === 0" class="empty-history">No guesses yet</div>
          <div v-for="(guess, index) in guesses" :key="index" class="guess-row">
            <div class="row-number">{{ index + 1 }}</div>
            <div class="pegs">
              <div v-for="(color, i) in guess" :key="i" :style="{ backgroundColor: color }" class="color-peg"></div>
            </div>
            <div class="feedback">
              <span v-for="i in codeLength" :key="i" :class="feedbacks[index][i-1]"></span>
            </div>
          </div>
        </div>
      </div>

      <div class="center-panel">
        <h3>Make Your Guess</h3>
        <div class="current-guess" @drop="handleDrop" @dragover="handleDragOver" @dragleave="handleDragLeave">
          <div
            v-for="(color, index) in currentGuess"
            :key="'guess-' + index"
            :style="{ backgroundColor: color }"
            class="color-peg guess-peg"
            @click="removeColor(index)"
            title="Click to remove"
          ></div>
          <div v-for="n in (codeLength - currentGuess.length)" :key="'empty-' + n" class="empty-peg"></div>
        </div>

        <div class="actions">
          <button 
            type="button" 
            class="btn-submit"
            :disabled="currentGuess.length !== codeLength || gameOver" 
            @click="submitGuess"
          >
            Submit Guess
          </button>
        </div>
      </div>

      <div class="right-panel">
        <h3>Colors</h3>
        <div class="color-picker">
          <div
            v-for="color in colors"
            :key="color"
            :style="{ backgroundColor: color }"
            class="color-option"
            :class="{ selected: currentGuess.includes(color) }"
            :draggable="!gameOver"
            @click="selectColor(color)"
            @dragstart="handleDragStart($event, color)"
            @dragend="handleDragEnd"
            title="Click to select or drag to guess area"
          ></div>
        </div>
      </div>
    </div>

    <div v-if="showAnswer" class="answer">
      <h3>🔓 Secret Code:</h3>
      <div class="answer-row">
        <div v-for="(color, index) in secretCode" :key="index" :style="{ backgroundColor: color }" class="color-peg"></div>
      </div>
    </div>
  </div>
</template>

<script>
const CODE_LENGTH = 4;
const MAX_ATTEMPTS = 10;

export default {
  name: 'GameBoard',
  data() {
    return {
      colors: ['red', 'blue', 'green', 'yellow', 'orange', 'purple'],
      secretCode: [],
      guesses: [],
      feedbacks: [],
      currentGuess: [],
      showAnswer: false,
      message: '',
      gameOver: false,
      codeLength: CODE_LENGTH,
      maxAttempts: MAX_ATTEMPTS,
      draggedColor: null,
      dragOverActive: false,
    };
  },
  methods: {
    startGame() {
      this.secretCode = Array.from({ length: this.codeLength }, () => this.colors[Math.floor(Math.random() * this.colors.length)]);
      this.guesses = [];
      this.feedbacks = [];
      this.currentGuess = [];
      this.showAnswer = false;
      this.message = '';
      this.gameOver = false;
      this.draggedColor = null;
    },
    selectColor(color) {
      if (this.gameOver) return;
      if (this.currentGuess.length < this.codeLength) {
        this.currentGuess.push(color);
      }
    },
    removeColor(index) {
      if (this.gameOver) return;
      this.currentGuess.splice(index, 1);
    },
    submitGuess() {
      if (this.currentGuess.length !== this.codeLength) {
        this.message = `Please select ${this.codeLength} colors before submitting!`;
        return;
      }

      this.guesses.push([...this.currentGuess]);
      const fb = this.evaluateGuess(this.currentGuess);
      this.feedbacks.push(fb);

      const blacks = fb.filter(p => p === 'black').length;
      if (blacks === this.codeLength) {
        this.message = '🎉 Congratulations! You guessed the correct code!';
        this.gameOver = true;
      } else if (this.guesses.length >= this.maxAttempts) {
        this.message = '😔 Game over — max attempts reached.';
        this.gameOver = true;
      } else {
        this.message = '';
      }

      this.currentGuess = [];
    },
    evaluateGuess(guess) {
      const feedback = [];
      const secretCopy = [...this.secretCode];
      const guessCopy = [...guess];

      // First: exact matches
      for (let i = 0; i < this.codeLength; i++) {
        if (guessCopy[i] === secretCopy[i]) {
          feedback.push('black');
          secretCopy[i] = null;
          guessCopy[i] = null;
        }
      }

      // Second: color-only matches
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

      // Fill to fixed length with 'empty'
      while (feedback.length < this.codeLength) feedback.push('empty');

      // Sort: blacks first, then whites, then empty
      feedback.sort((a, b) => {
        const order = { black: 0, white: 1, empty: 2 };
        return order[a] - order[b];
      });

      return feedback;
    },
    revealAnswer() {
      this.showAnswer = !this.showAnswer;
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
      }
    },
  },
  mounted() {
    this.startGame();
  },
};
</script>

<style scoped>
* {
  box-sizing: border-box;
}

.game-board {
  display: flex;
  flex-direction: column;
  align-items: center;
  min-height: 100vh;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  padding: 30px 20px;
  font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
  color: #333;
}

h1 {
  color: white;
  text-shadow: 2px 2px 4px rgba(0, 0, 0, 0.3);
  margin-bottom: 20px;
  font-size: 2.5em;
}

h3 {
  color: #333;
  margin: 10px 0;
  font-size: 1.1em;
}

.controls {
  display: flex;
  gap: 15px;
  margin-bottom: 20px;
}

.btn-primary,
.btn-secondary,
.btn-submit {
  padding: 10px 20px;
  border: none;
  border-radius: 8px;
  font-size: 1em;
  cursor: pointer;
  font-weight: 600;
  transition: all 0.3s ease;
}

.btn-primary {
  background-color: #4CAF50;
  color: white;
}

.btn-primary:hover:not(:disabled) {
  background-color: #45a049;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0, 0, 0, 0.2);
}

.btn-secondary {
  background-color: #2196F3;
  color: white;
}

.btn-secondary:hover {
  background-color: #0b7dda;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0, 0, 0, 0.2);
}

.btn-submit {
  background-color: #ff9800;
  color: white;
  padding: 12px 30px;
  font-size: 1.1em;
}

.btn-submit:hover:not(:disabled) {
  background-color: #e68900;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0, 0, 0, 0.2);
}

.btn-submit:disabled {
  background-color: #ccc;
  cursor: not-allowed;
  opacity: 0.6;
}

.status {
  padding: 12px 20px;
  border-radius: 8px;
  margin-bottom: 15px;
  font-weight: 600;
  min-width: 300px;
  text-align: center;
}

.status-info {
  background-color: #fff3cd;
  color: #856404;
  border: 1px solid #ffeaa7;
}

.status-win {
  background-color: #d4edda;
  color: #155724;
  border: 1px solid #c3e6cb;
}

.attempts-counter {
  color: white;
  font-size: 1.1em;
  font-weight: 600;
  margin-bottom: 15px;
  background-color: rgba(0, 0, 0, 0.2);
  padding: 8px 16px;
  border-radius: 20px;
}

.main-container {
  display: flex;
  gap: 30px;
  background-color: white;
  padding: 25px;
  border-radius: 12px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.15);
  max-width: 1200px;
  width: 100%;
}

.left-panel,
.center-panel,
.right-panel {
  flex: 1;
  min-width: 200px;
}

.left-panel {
  max-height: 500px;
  overflow-y: auto;
}

.guess-list {
  border: 2px solid #e0e0e0;
  padding: 15px;
  border-radius: 8px;
  background-color: #f9f9f9;
  min-height: 200px;
}

.empty-history {
  text-align: center;
  color: #999;
  padding: 20px;
  font-style: italic;
}

.guess-row {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 12px;
  padding: 10px;
  background-color: white;
  border-radius: 6px;
  border-left: 4px solid #667eea;
}

.row-number {
  width: 30px;
  text-align: center;
  font-weight: bold;
  color: #667eea;
  font-size: 0.9em;
}

.pegs {
  display: flex;
  gap: 8px;
}

.color-peg {
  width: 32px;
  height: 32px;
  border: 2px solid #333;
  border-radius: 50%;
  cursor: pointer;
  transition: all 0.2s ease;
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
}

.guess-peg {
  cursor: pointer;
}

.guess-peg:hover {
  transform: scale(1.1);
  box-shadow: 0 4px 8px rgba(0, 0, 0, 0.2);
}

.empty-peg {
  width: 32px;
  height: 32px;
  border: 2px dashed #ccc;
  border-radius: 50%;
}

.feedback {
  display: flex;
  gap: 6px;
  margin-left: auto;
}

.feedback span {
  width: 12px;
  height: 12px;
  border-radius: 50%;
  border: 1px solid #333;
}

.feedback .black {
  background-color: black;
}

.feedback .white {
  background-color: white;
  border: 1px solid #333;
}

.feedback .empty {
  background-color: transparent;
  border: 1px dotted #ddd;
}

.center-panel {
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.current-guess {
  display: flex;
  gap: 10px;
  justify-content: center;
  margin: 20px 0;
  padding: 20px;
  border: 3px dashed #667eea;
  border-radius: 10px;
  min-height: 80px;
  background-color: #f0f4ff;
  transition: all 0.3s ease;
}

.current-guess.drag-over {
  background-color: #e0e8ff;
  border-color: #764ba2;
  box-shadow: 0 0 10px rgba(102, 126, 234, 0.4);
}

.actions {
  display: flex;
  justify-content: center;
  gap: 10px;
}

.right-panel {
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.color-picker {
  display: flex;
  flex-direction: column;
  gap: 12px;
  background-color: #f9f9f9;
  padding: 15px;
  border-radius: 8px;
  border: 2px solid #e0e0e0;
}

.color-option {
  width: 50px;
  height: 50px;
  border: 3px solid #333;
  border-radius: 50%;
  cursor: pointer;
  transition: all 0.3s ease;
  box-shadow: 0 2px 6px rgba(0, 0, 0, 0.15);
  position: relative;
}

.color-option:hover {
  transform: scale(1.15);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.3);
}

.color-option.selected {
  box-shadow: 0 0 0 6px rgba(102, 126, 234, 0.5), 0 0 0 8px white, 0 4px 12px rgba(0, 0, 0, 0.3);
  transform: scale(1.1);
}

.color-option.selected::after {
  content: '✓';
  position: absolute;
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%);
  color: white;
  font-weight: bold;
  font-size: 1.5em;
  text-shadow: 0 1px 3px rgba(0, 0, 0, 0.5);
}

.answer {
  margin-top: 30px;
  padding: 20px;
  background-color: rgba(255, 255, 255, 0.95);
  border-radius: 10px;
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.2);
}

.answer-row {
  display: flex;
  justify-content: center;
  gap: 15px;
}

@media (max-width: 1024px) {
  .main-container {
    flex-direction: column;
    gap: 20px;
  }

  .color-picker {
    flex-direction: row;
    flex-wrap: wrap;
    justify-content: center;
  }
}
</style>