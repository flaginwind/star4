<template>
  <div class="game-board">
    <h2>Mastermind Game</h2>
    <div class="guess-list">
      <div v-for="(guess, index) in guesses" :key="index" class="guess-row">
        <div class="row-number">{{ index + 1 }}</div>
        <div v-for="(color, i) in guess" :key="i" :style="{ backgroundColor: color }" class="color-peg"></div>
        <div class="feedback">
          <span v-for="(feedback, j) in feedbacks[index]" :key="j" :class="feedback"></span>
        </div>
      </div>
    </div>
    <div class="color-picker">
      <div
        v-for="color in colors"
        :key="color"
        :style="{ backgroundColor: color }"
        class="color-option"
        @click="selectColor(color)"
      ></div>
    </div>
    <div class="current-guess">
      <div
        v-for="(color, index) in currentGuess"
        :key="index"
        :style="{ backgroundColor: color }"
        class="color-peg"
        @click="removeColor(index)"
      ></div>
      <div
        v-for="n in (4 - currentGuess.length)"
        :key="n"
        class="empty-peg"
      ></div>
    </div>
    <button :disabled="currentGuess.length !== 4" @click="submitGuess">Submit Guess</button>
    <button @click="revealAnswer">Show Answer</button>
    <div v-if="showAnswer" class="answer">
      <h3>Answer:</h3>
      <div class="answer-row">
        <div v-for="(color, index) in secretCode" :key="index" :style="{ backgroundColor: color }" class="color-peg"></div>
      </div>
    </div>
  </div>
</template>

<script>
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
    };
  },
  methods: {
    startGame() {
      this.secretCode = Array.from({ length: 4 }, () => this.colors[Math.floor(Math.random() * this.colors.length)]);
      this.guesses = [];
      this.feedbacks = [];
      this.currentGuess = [];
      this.showAnswer = false;
    },
    selectColor(color) {
      if (this.currentGuess.length < 4) {
        this.currentGuess.push(color);
      }
    },
    removeColor(index) {
      this.currentGuess.splice(index, 1);
    },
    submitGuess() {
      if (this.currentGuess.length === 4) {
        this.guesses.push([...this.currentGuess]);
        this.feedbacks.push(this.evaluateGuess(this.currentGuess));
        if (JSON.stringify(this.currentGuess) === JSON.stringify(this.secretCode)) {
          alert('Congratulations! You guessed the correct code!');
        }
        this.currentGuess = [];
      } else {
        alert('Please select 4 colors before submitting!');
      }
    },
    evaluateGuess(guess) {
      const feedback = [];
      const secretCopy = [...this.secretCode];
      const guessCopy = [...guess];

      // Check for correct color and position
      guessCopy.forEach((color, index) => {
        if (color === secretCopy[index]) {
          feedback.push('black');
          secretCopy[index] = null;
          guessCopy[index] = null;
        }
      });

      // Check for correct color but wrong position
      guessCopy.forEach((color, index) => {
        if (color && secretCopy.includes(color)) {
          feedback.push('white');
          secretCopy[secretCopy.indexOf(color)] = null;
        }
      });

      return feedback;
    },
    revealAnswer() {
      this.showAnswer = !this.showAnswer;
    },
  },
  mounted() {
    this.startGame();
  },
};
</script>

<style scoped>
.game-board {
  display: flex;
  flex-direction: column;
  align-items: center;
  margin-top: 20px;
}
.guess-list {
  width: 300px;
  border: 2px solid #000;
  padding: 10px;
  margin-bottom: 20px;
}
.guess-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 10px;
}
.row-number {
  width: 20px;
  text-align: center;
  font-weight: bold;
  margin-right: 10px;
}
.color-peg {
  width: 30px;
  height: 30px;
  border: 1px solid #000;
  border-radius: 50%;
}
.empty-peg {
  width: 30px;
  height: 30px;
  border: 1px dashed #ccc;
  border-radius: 50%;
}
.feedback {
  display: flex;
  gap: 5px;
}
.feedback span {
  width: 10px;
  height: 10px;
  border-radius: 50%;
}
.feedback .black {
  background-color: black;
}
.feedback .white {
  background-color: white;
  border: 1px solid #000;
}
.color-picker {
  display: flex;
  gap: 10px;
  margin-bottom: 20px;
}
.color-option {
  width: 30px;
  height: 30px;
  border: 1px solid #000;
  border-radius: 50%;
  cursor: pointer;
}
.current-guess {
  display: flex;
  justify-content: space-between;
  margin-bottom: 20px;
}
.answer {
  margin-top: 20px;
}
.answer-row {
  display: flex;
  justify-content: center;
  gap: 10px;
}
button:disabled {
  background-color: #ccc;
  cursor: not-allowed;
}
</style>