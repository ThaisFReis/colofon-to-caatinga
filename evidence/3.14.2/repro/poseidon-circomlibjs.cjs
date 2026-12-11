const { buildPoseidon } = require("circomlibjs");
buildPoseidon().then(p => console.log("circomlibjs poseidon([1,2]):     ", p.F.toString(p([1n, 2n]))));
