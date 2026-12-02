import { useEffect, useState } from "react";
import { invoke } from "@tauri-apps/api/core";

export function App() {
  const [version, setVersion] = useState<string>("");

  useEffect(() => {
    invoke<string>("version")
      .then(setVersion)
      .catch(() => setVersion(""));
  }, []);

  return (
    <main>
      <h1>Awwthenticator</h1>
      <p>Windows shell scaffold — UI recreation lands in Phase 3.</p>
      <p>Tauri command response: {version}</p>
    </main>
  );
}
