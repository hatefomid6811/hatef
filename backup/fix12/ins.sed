/Widget _pageTitle() {/{
i\
  Widget _tabStrip() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double w = constraints.maxWidth;
          final double h = w * 368 / 1480;
          return SizedBox(
            width: w,
            height: h,
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                return Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/edu_tabbar.jpg',
                        fit: BoxFit.fill,
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      top: h * 0.075,
                      bottom: h * 0.22,
                      right: w / 4 * _tabController.index,
                      width: w / 4,
                      child: IgnorePointer(
                        child: Container(
                          margin: EdgeInsets.symmetric(horizontal: w * 0.012),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x1A2E7BD6), Color(0x332E7BD6)],
                            ),
                            borderRadius: BorderRadius.circular(h * 0.20),
                            border: const Border(
                              bottom: BorderSide(
                                color: Color(0xFF2E7BD6),
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(
                        children: List.generate(4, (index) {
                          return Expanded(
                            child: Semantics(
                              button: true,
                              label: _tabs[index][0] as String,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (index == 3) {
                                    _openAttendanceReports();
                                  } else {
                                    _tabController.animateTo(index);
                                  }
                                },
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
