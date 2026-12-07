import { formatDate } from '../dates'
import { deadlineOf, fitsDeadline, isFiller, pubIcon, PUB_KINDS, STATUSES } from '../types'
import { Thumb } from './Thumb'
import type { Pub } from '../types'
import { Sheet } from './Sheet'

/** Choisir une publication en réserve (sans date) pour la planifier un jour donné. */
export function PlanSheet({
  date,
  pubs,
  onPick,
  onNewMakeup,
  onClose,
}: {
  date: string
  pubs: Pub[]
  onPick: (pub: Pub) => void
  onNewMakeup: () => void
  onClose: () => void
}) {
  const reserve = pubs
    .filter((p) => !p.date && p.status !== 'publie')
    // Pas de contenu dont la date limite tombe avant ce jour-là
    .filter((p) => fitsDeadline(p, date))
    // Photos / vidéos prêtes en premier : ce sont les "jokers"
    .sort((a, b) => score(b) - score(a))

  return (
    <Sheet title={`Planifier le ${formatDate(date)}`} onClose={onClose}>
      {reserve.length ? (
        <>
          <p className="muted">Publications en réserve :</p>
          {reserve.map((p) => (
            <article key={p.id} className="card with-thumb">
              <Thumb urls={p.photos} icon={pubIcon(p)} />
              <div className="card-body">
                <div className="card-top">
                  <button type="button" className="stretch" onClick={() => onPick(p)}>{p.displayTitle}</button>
                  <span className={`badge status-${p.status}`}>{STATUSES[p.status]}</span>
                </div>
                <div className="card-meta">
                  <span>{PUB_KINDS[p.kind]}</span>
                  {deadlineOf(p) && <span>avant le {formatDate(deadlineOf(p)!)}</span>}
                </div>
              </div>
            </article>
          ))}
        </>
      ) : (
        <p className="muted">Aucune publication en réserve.</p>
      )}
      <button className="link" onClick={onNewMakeup}>+ Nouveau contenu ce jour-là</button>
    </Sheet>
  )
}

function score(p: Pub) {
  return (isFiller(p) ? 2 : 0) + (p.status === 'pret' ? 1 : 0)
}
