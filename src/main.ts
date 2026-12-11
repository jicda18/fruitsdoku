import { FindSolutions } from "./common/FindSolutions.js";
import { ValidateBoard } from "./common/ValidateBoard.js";

const board = [
  [0, 0, 0, 0, 0, 0, 0, 0, 0],
  [0, 1, 1, 1, 1, 1, 2, 3, 3],
  [0, 1, 4, 4, 5, 2, 2, 3, 6],
  [0, 1, 7, 4, 5, 2, 3, 3, 6],
  [0, 1, 7, 4, 5, 2, 3, 8, 6],
  [0, 1, 7, 4, 5, 8, 8, 8, 8],
  [0, 1, 7, 4, 5, 5, 5, 5, 8],
  [0, 1, 7, 4, 4, 4, 4, 5, 8],
  [0, 1, 7, 7, 7, 7, 7, 5, 8],
];

console.log(ValidateBoard(board.flat()));
console.log(FindSolutions(board.flat()));
// console.log(FindSolutions(board.flat(), true));
