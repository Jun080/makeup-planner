import { useEffect, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { useDialog } from '../dialog'

type Options = {
  title: string
  message?: string
  confirmLabel?: string
  /** Action destructrice (suppression) : bouton rouge. */
  danger?: boolean
}
type Request = Options & { resolve: (ok: boolean) => void }

let show: ((req: Request) => void) | null = null

/** Remplace `confirm()` : ouvre la fenêtre de confirmation de l'appli et attend la réponse. */
export function ask(options: Options): Promise<boolean> {
  return new Promise((resolve) => {
    if (show) show({ ...options, resolve })
    else resolve(window.confirm(options.title)) // secours si la fenêtre n'est pas montée
  })
}

/** À placer une fois dans l'appli. */
export function ConfirmHost() {
  const [req, setReq] = useState<Request | null>(null)

  useEffect(() => {
    show = setReq
    return () => {
      show = null
    }
  }, [])

  if (!req) return null
  return <ConfirmDialog req={req} onDone={() => setReq(null)} />
}

function ConfirmDialog({ req, onDone }: { req: Request; onDone: () => void }) {
  const ref = useRef<HTMLDivElement>(null)
  function close(ok: boolean) {
    req.resolve(ok)
    onDone()
  }
  useDialog(ref, () => close(false))

  return createPortal(
    <div className="confirm-backdrop" onClick={() => close(false)}>
      <div
        ref={ref}
        className="confirm"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="confirm-title"
        aria-describedby={req.message ? 'confirm-message' : undefined}
        tabIndex={-1}
        onClick={(e) => e.stopPropagation()}
      >
        <h2 id="confirm-title">{req.title}</h2>
        {req.message && <p id="confirm-message">{req.message}</p>}
        <div className="confirm-actions">
          {/* Suppression : le focus part sur « Annuler », pour ne rien effacer d'un appui sur Entrée */}
          <button onClick={() => close(false)} data-autofocus={req.danger || undefined}>Annuler</button>
          <button className={req.danger ? 'primary danger-fill' : 'primary'} onClick={() => close(true)} data-autofocus={!req.danger || undefined}>
            {req.confirmLabel ?? 'Confirmer'}
          </button>
        </div>
      </div>
    </div>,
    document.body,
  )
}
