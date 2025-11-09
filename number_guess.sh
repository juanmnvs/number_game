#!/bin/bash

# PSQL variable for database querying
PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

# Generate a random secret number between 1 and 1000
SECRET_NUMBER=$(( $RANDOM % 1000 + 1 ))
GUESSES=0

# --- USERNAME INPUT AND DATABASE CHECK ---

echo "Enter your username:"
read USERNAME

# Check if the username exists in the database
USER_INFO=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$USERNAME'")

if [[ -z $USER_INFO ]]
then
  # New user
  echo "Welcome, $USERNAME! It looks like this is your first time here."
else
  # Existing user
  IFS='|' read GAMES_PLAYED BEST_GAME <<< "$USER_INFO"
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

# --- GUESSING GAME LOOP ---

echo "Guess the secret number between 1 and 1000:"

# Function to read and validate the guess
GUESS_INPUT() {
  read GUESS
  GUESSES=$((GUESSES + 1))
}

# Initial guess
GUESS_INPUT

while true
do
  # Check if the input is an integer
  if ! [[ $GUESS =~ ^[0-9]+$ ]]
  then
    echo "That is not an integer, guess again:"
    GUESS_INPUT
    continue
  fi

  # Check if the guess is the secret number
  if [[ $GUESS -eq $SECRET_NUMBER ]]
  then
    break
  fi

  # Give a hint and ask for another guess
  if [[ $GUESS -lt $SECRET_NUMBER ]]
  then
    echo "It's higher than that, guess again:"
  else
    echo "It's lower than that, guess again:"
  fi
  
  GUESS_INPUT
done

# --- GAME OVER AND DATABASE UPDATE ---

# Winning message
echo "You guessed it in $GUESSES tries. The secret number was $SECRET_NUMBER. Nice job!"

# Insert or Update database records

if [[ -z $USER_INFO ]]
then
  # Insert new user record
  INSERT_USER_RESULT=$($PSQL "INSERT INTO users(username, games_played, best_game) VALUES('$USERNAME', 1, $GUESSES)")
else
  # Update existing user record

  # Calculate new games played and best game
  NEW_GAMES_PLAYED=$((GAMES_PLAYED + 1))
  NEW_BEST_GAME=$BEST_GAME
  
  # Only update best_game if the current game was better
  if [[ $GUESSES -lt $BEST_GAME || $BEST_GAME -eq 0 ]]
  then
    NEW_BEST_GAME=$GUESSES
  fi

  UPDATE_USER_RESULT=$($PSQL "UPDATE users SET games_played=$NEW_GAMES_PLAYED, best_game=$NEW_BEST_GAME WHERE username='$USERNAME'")
fi

exit 0
