import * as React from "react"

const MOBILE_BREAKPOINT = 768
const QUERY = `(max-width: ${MOBILE_BREAKPOINT - 1}px)`

/**
 * Whether the viewport is narrow enough for the sidebar to become a sheet.
 *
 * Written with useSyncExternalStore rather than the useState/useEffect pair
 * shadcn ships. The generated version sets state synchronously inside an
 * effect, which React's lint rule flags for cascading renders, and it starts
 * as `undefined` so the first paint is always the desktop layout. Subscribing
 * to the media query directly avoids both, and the third argument gives the
 * server a defined answer instead of a hydration mismatch.
 */
function subscribe(onChange: () => void) {
  const query = window.matchMedia(QUERY)

  query.addEventListener("change", onChange)

  return () => query.removeEventListener("change", onChange)
}

export function useIsMobile() {
  return React.useSyncExternalStore(
    subscribe,
    () => window.matchMedia(QUERY).matches,
    // Rendered on the server, where there is no viewport. Desktop is the
    // safer default: it renders the sidebar rather than a collapsed sheet.
    () => false,
  )
}
