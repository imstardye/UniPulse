use futures_util::{Stream, StreamExt};

pub(super) async fn follow(readings: impl Stream<Item = bool>, mut set: impl FnMut(bool)) {
    // Keep cargo-expand output readable by the bridge generator's syn parser.
    let mut readings = Box::pin(readings);
    while let Some(unseen) = readings.next().await {
        set(unseen);
    }
    set(false);
}

#[cfg(test)]
mod tests {
    use super::follow;
    use futures_util::stream;

    fn set_by(readings: &[bool]) -> Vec<bool> {
        let mut set = Vec::new();
        tokio::runtime::Builder::new_current_thread()
            .build()
            .unwrap()
            .block_on(follow(stream::iter(readings.to_vec()), |unseen| {
                set.push(unseen)
            }));
        set
    }

    #[test]
    fn an_ended_lock_signal_counts_the_screens_seen_again() {
        assert_eq!(set_by(&[false, true]), [false, true, false]);
    }

    #[test]
    fn a_signal_with_no_readings_leaves_the_screens_seen() {
        assert_eq!(set_by(&[]), [false]);
    }
}
