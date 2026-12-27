INTERFACE OddRoot;

PROCEDURE Initialize();
(* Establish module initialization before the C test calls Create. *)
PROCEDURE Create(): REFANY;
PROCEDURE Observe(r: REFANY);

END OddRoot.
